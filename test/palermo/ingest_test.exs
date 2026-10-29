defmodule Palermo.IngestTest do
  use Palermo.DataCase, async: true

  import Palermo.LigaPalermoFixtures
  require Ash.Query

  alias Palermo.Ingest
  alias Palermo.Ingest.{Document, ScrapeWorker, Sources}
  alias Palermo.League.{Division, Fixture, Game, SourceSnapshot, Standing}

  setup do
    stub_sheets(Palermo.Ingest.Fetcher)
    %{config: Sources.fetch!("serie-b")}
  end

  test "imports a division's fixtures, games and official tables", %{config: config} do
    Phoenix.PubSub.subscribe(Palermo.PubSub, Ingest.topic("serie-b"))

    assert {:ok, :changed} = Ingest.run(config)
    assert_receive {:official_updated, "serie-b"}
    assert_enqueued worker: Palermo.Standings.CheckWorker, args: %{division: "serie-b"}

    document = expected_document(config)
    division = Palermo.League.get_division!("serie-b")
    assert division.checked_at && division.changed_at == division.checked_at

    official_results =
      for c <- document.categories,
          competition <- [:apertura, :clausura],
          m <- c.competitions[competition].results,
          do: m

    assert count(Game) == length(official_results)

    assert count(Fixture) ==
             official_results |> Enum.map(& &1.position) |> Enum.uniq() |> length()

    tables =
      for competition <- Document.competitions(),
          rows <- [
            document.general_tables[competition]
            | Enum.map(document.categories, & &1.competitions[competition].standings)
          ],
          do: length(rows)

    assert count(Standing) == Enum.sum(tables)
    assert count(SourceSnapshot) == 4

    detailed = Game |> Ash.Query.filter(not is_nil(details)) |> Ash.read!()
    assert length(detailed) == Enum.count(official_results, &Map.has_key?(&1, :details))
  end

  test "an unchanged sheet only records the check", %{config: config} do
    {:ok, :changed} = Ingest.run(config)
    first = Palermo.League.get_division!("serie-b")

    assert {:ok, :unchanged} = Ingest.run(config)
    second = Palermo.League.get_division!("serie-b")

    assert second.changed_at == first.changed_at
    assert DateTime.after?(second.checked_at, first.checked_at)
    assert count(SourceSnapshot) == 4
  end

  test "a corrected sheet updates scores and drops results the league removed", %{config: config} do
    {:ok, :changed} = Ingest.run(config)
    game_ids = Game |> Ash.read!() |> MapSet.new(& &1.id)

    results_url = Sources.csv_urls(config).results
    edited = drop_first_fixture(body!(results_url))
    refute edited == body!(results_url)

    Req.Test.stub(Palermo.Ingest.Fetcher, fn conn ->
      url = "#{conn.scheme}://#{conn.host}#{conn.request_path}?#{conn.query_string}"
      Plug.Conn.send_resp(conn, 200, if(url == results_url, do: edited, else: body!(url)))
    end)

    assert {:ok, :changed} = Ingest.run(config)
    remaining = Game |> Ash.read!() |> MapSet.new(& &1.id)

    assert MapSet.subset?(remaining, game_ids)
    assert MapSet.size(remaining) < MapSet.size(game_ids)
    assert count(SourceSnapshot) == 5
  end

  test "a failed fetch leaves the previous import in place", %{config: config} do
    {:ok, :changed} = Ingest.run(config)
    games = count(Game)

    Req.Test.stub(Palermo.Ingest.Fetcher, &Plug.Conn.send_resp(&1, 500, ""))

    assert {:error, {:http_status, _url, 500}} = Ingest.run(config)
    assert count(Game) == games
  end

  test "the worker imports the division named in its args" do
    assert :ok = perform_job(ScrapeWorker, %{division: "serie-a"})
    assert %Division{} = Palermo.League.get_division!("serie-a")
  end

  test "stale divisions are queued on boot", %{config: config} do
    {:ok, :changed} = Ingest.run(config)

    Ingest.enqueue_stale()

    assert_enqueued worker: ScrapeWorker, args: %{division: "serie-a"}
    refute_enqueued worker: ScrapeWorker, args: %{division: "serie-b"}
  end

  defp count(resource), do: Ash.count!(resource)

  defp expected_document(config) do
    urls = Sources.csv_urls(config)

    Document.build(%{
      results: body!(urls.results),
      apertura_standings: body!(urls.apertura_standings),
      season_standings: body!(urls.season_standings),
      match_details: Enum.map(config.match_detail_sources, &Map.put(&1, :csv, body!(&1.csv_url)))
    })
  end

  # Removes the first fixture: two consecutive club rows of the results sheet.
  defp drop_first_fixture(csv) do
    lines = String.split(csv, ~r/(?<=\n)/)
    index = Enum.find_index(lines, &club_row?/1)
    lines |> List.delete_at(index) |> List.delete_at(index) |> Enum.join()
  end

  defp club_row?(line) do
    case Palermo.Ingest.CSV.parse(line) do
      [[_, _, team | goals]] ->
        Palermo.Ingest.Cells.team_name?(Palermo.Ingest.Cells.normalize_team(team)) and
          Enum.any?(goals, &Palermo.Ingest.Cells.to_number/1)

      _ ->
        false
    end
  end
end
