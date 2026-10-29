defmodule Palermo.Ingest do
  @moduledoc """
  Imports a division's official data. Each run fetches every sheet; when none
  changed since the last import it only records the check. Otherwise it keeps
  the new bodies, replaces the division's fixtures, games and tables inside one
  transaction, and broadcasts `{:official_updated, slug}` on `topic(slug)`.
  """

  require Ash.Query

  alias Palermo.Ingest.{Document, Fetcher, ScrapeWorker, Sources}
  alias Palermo.League.{Category, Club, Fixture, Game, SourceSnapshot, Standing}

  def topic(slug), do: "league:" <> slug

  def run(config) do
    with {:ok, sources} <- fetch(config) do
      division = Palermo.League.upsert_division!(Map.take(config, [:slug, :name, :season]))
      hashes = Map.new(sources, fn {url, body} -> {url, sha256(body)} end)
      now = DateTime.utc_now()

      if hashes == division.source_hashes do
        Ash.update!(division, %{checked_at: now}, action: :record_check)
        {:ok, :unchanged}
      else
        document = config |> bodies(sources) |> Document.build()

        {:ok, _} =
          Palermo.Repo.transaction(fn ->
            keep_changed_sources(division, sources, hashes)
            import_document(division, document)
            Oban.insert!(Palermo.Standings.CheckWorker.new(%{division: config.slug}))
            attrs = %{checked_at: now, changed_at: now, source_hashes: hashes}
            # No notifiers on Division; skip collecting notifications inside the transaction.
            Ash.update!(division, attrs, action: :record_check, return_notifications?: true)
          end)

        Phoenix.PubSub.broadcast(
          Palermo.PubSub,
          topic(config.slug),
          {:official_updated, config.slug}
        )

        {:ok, :changed}
      end
    end
  end

  @doc "Queues an import for every division not fetched within the last hour."
  def enqueue_stale do
    cutoff = DateTime.add(DateTime.utc_now(), -3600)
    checked = Map.new(Palermo.League.list_divisions!(), &{{&1.season, &1.slug}, &1.checked_at})

    Sources.divisions()
    |> Enum.filter(fn config ->
      checked_at = checked[{config.season, config.slug}]
      is_nil(checked_at) or DateTime.before?(checked_at, cutoff)
    end)
    |> Enum.map(&Oban.insert!(ScrapeWorker.new(%{division: &1.slug})))
  end

  defp fetch(config) do
    urls =
      Map.values(Sources.csv_urls(config)) ++ Enum.map(config.match_detail_sources, & &1.csv_url)

    urls
    |> Task.async_stream(fn url -> {url, Fetcher.get(url)} end, timeout: :infinity)
    |> Enum.reduce_while({:ok, %{}}, fn
      {:ok, {url, {:ok, body}}}, {:ok, acc} -> {:cont, {:ok, Map.put(acc, url, body)}}
      {:ok, {_url, {:error, reason}}}, _ -> {:halt, {:error, reason}}
    end)
  end

  defp bodies(config, sources) do
    urls = Sources.csv_urls(config)

    %{
      results: sources[urls.results],
      apertura_standings: sources[urls.apertura_standings],
      season_standings: sources[urls.season_standings],
      match_details:
        Enum.map(config.match_detail_sources, &Map.put(&1, :csv, sources[&1.csv_url]))
    }
  end

  defp keep_changed_sources(division, sources, hashes) do
    sources
    |> Enum.reject(fn {url, _} -> division.source_hashes[url] == hashes[url] end)
    |> Enum.map(fn {url, body} ->
      %{division_id: division.id, url: url, sha256: hashes[url], body: body}
    end)
    |> bulk_create!(SourceSnapshot, :create)
  end

  defp import_document(division, document) do
    categories =
      document.categories
      |> Enum.map(&%{name: &1.name})
      |> bulk_create!(Category, :upsert)
      |> Map.new(&{&1.name, &1.id})

    clubs =
      document
      |> club_names()
      |> Enum.map(&%{division_id: division.id, name: &1})
      |> bulk_create!(Club, :upsert)
      |> Map.new(&{&1.name, &1.id})

    Palermo.League.Kits.fill_missing(division.id)

    matches =
      for category <- document.categories,
          competition <- [:apertura, :clausura],
          match <- category.competitions[competition].results,
          do: {competition, category.name, match}

    fixtures =
      matches
      |> Enum.map(fn {competition, _category, match} ->
        %{
          division_id: division.id,
          competition: competition,
          round: match.round,
          round_number: round_number(match.round),
          home_club_id: clubs[match.home],
          away_club_id: clubs[match.away],
          position: match.position
        }
      end)
      |> Enum.uniq_by(&fixture_key/1)
      |> bulk_create!(Fixture, :upsert)
      |> Map.new(&{fixture_key(&1), &1.id})

    games =
      matches
      |> Enum.map(fn {competition, category, match} ->
        key = {competition, match.round, clubs[match.home], clubs[match.away]}

        %{
          fixture_id: fixtures[key],
          category_id: categories[category],
          home_goals: match.home_goals,
          away_goals: match.away_goals,
          details: match[:details]
        }
      end)
      |> Enum.uniq_by(&{&1.fixture_id, &1.category_id})
      |> bulk_create!(Game, :upsert)

    # Results the league removed or corrected (teams, fecha) go away with the import.
    fixture_ids = Map.values(fixtures)
    game_ids = Enum.map(games, & &1.id)

    Fixture
    |> Ash.Query.filter(division_id == ^division.id and id not in ^fixture_ids)
    |> bulk_destroy!()

    Game
    |> Ash.Query.filter(fixture.division_id == ^division.id and id not in ^game_ids)
    |> bulk_destroy!()

    Standing |> Ash.Query.filter(division_id == ^division.id) |> bulk_destroy!()

    for competition <- Document.competitions(),
        {category, rows} <- [
          {nil, document.general_tables[competition]}
          | Enum.map(document.categories, &{&1.name, &1.competitions[competition].standings})
        ],
        row <- rows do
      row
      |> Map.take([
        :position,
        :played,
        :won,
        :drawn,
        :lost,
        :goals_for,
        :goals_against,
        :points,
        :goal_difference
      ])
      |> Map.merge(%{
        division_id: division.id,
        competition: competition,
        category_id: category && categories[category],
        club_id: clubs[row.team]
      })
    end
    |> bulk_create!(Standing, :create)

    :ok
  end

  defp club_names(document) do
    general =
      Enum.flat_map(Map.values(document.general_tables), fn rows -> Enum.map(rows, & &1.team) end)

    per_category =
      for category <- document.categories,
          {_competition, table} <- category.competitions,
          name <-
            Enum.map(table.standings, & &1.team) ++
              Enum.flat_map(table.results, &[&1.home, &1.away]),
          do: name

    Enum.uniq(general ++ per_category)
  end

  defp fixture_key(fixture),
    do: {fixture.competition, fixture.round, fixture.home_club_id, fixture.away_club_id}

  defp round_number(round) do
    case Integer.parse(round) do
      {number, _} -> number
      :error -> nil
    end
  end

  defp sha256(body), do: :crypto.hash(:sha256, body) |> Base.encode16(case: :lower)

  defp bulk_create!([], _resource, _action), do: []

  defp bulk_create!(inputs, resource, action) do
    %Ash.BulkResult{status: :success, records: records} =
      Ash.bulk_create(inputs, resource, action,
        return_records?: true,
        return_errors?: true,
        stop_on_error?: true,
        batch_size: 500
      )

    records
  end

  defp bulk_destroy!(query) do
    %Ash.BulkResult{status: :success} =
      Ash.bulk_destroy(query, :destroy, %{}, strategy: [:atomic, :stream], return_errors?: true)
  end
end
