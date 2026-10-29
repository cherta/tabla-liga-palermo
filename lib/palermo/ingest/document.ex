defmodule Palermo.Ingest.Document do
  @moduledoc """
  Builds one division's official data from its fetched sheets: general tables,
  and per category the standings, results and still-pending pairings for the
  Apertura, Clausura and annual competitions.
  """

  alias Palermo.Ingest.{Cells, CSV, Parser}

  @competitions [:apertura, :clausura, :anual]

  def competitions, do: @competitions

  @doc """
  `bodies` holds the raw CSV for `:results`, `:apertura_standings` and
  `:season_standings`, plus `:match_details` as a list of detail sources with
  their `:csv`.
  """
  def build(bodies) do
    results = Parser.parse_results(CSV.parse(bodies.results))
    apertura = Parser.parse_standings(CSV.parse(bodies.apertura_standings))
    season = Parser.parse_season_standings(CSV.parse(bodies.season_standings))
    details = Parser.parse_match_details(bodies.match_details)

    results =
      Map.new([:apertura, :clausura], fn competition ->
        {competition, Parser.merge_match_details(results[competition], details[competition])}
      end)

    assemble(results, %{apertura: apertura, clausura: season.clausura, anual: season.anual})
  end

  @doc """
  Builds the document from Apertura and Clausura results by category, and the
  official tables per competition as `%{by_category: %{category => rows}, general: rows}`.
  """
  def assemble(results, standings) do
    results = Map.put(results, :anual, combine(results))

    %{
      general_tables: Map.new(@competitions, &{&1, standings[&1].general}),
      categories: build_categories(results, standings)
    }
  end

  defp combine(results) do
    for category <- Enum.uniq(Map.keys(results.apertura) ++ Map.keys(results.clausura)),
        into: %{} do
      {category,
       prefix_rounds(results.apertura[category], "Apertura") ++
         prefix_rounds(results.clausura[category], "Clausura")}
    end
  end

  defp prefix_rounds(nil, _), do: []

  defp prefix_rounds(matches, label),
    do: Enum.map(matches, &%{&1 | round: "#{label} · #{&1.round}"})

  defp build_categories(results, standings) do
    @competitions
    |> Enum.flat_map(&(Map.keys(standings[&1].by_category) ++ Map.keys(results[&1])))
    |> Enum.uniq()
    |> Enum.filter(fn category ->
      Enum.any?(@competitions, fn competition ->
        Map.get(results[competition], category, []) != [] or
          Enum.any?(Map.get(standings[competition].by_category, category, []), &(&1.played > 0))
      end)
    end)
    |> Enum.sort_by(&{-category_number(&1), &1})
    |> Enum.map(fn name ->
      competitions =
        Map.new(@competitions, fn competition ->
          rows = Map.get(standings[competition].by_category, name, [])
          matches = Map.get(results[competition], name, [])

          teams =
            (Enum.map(rows, & &1.team) ++ Enum.flat_map(matches, &[&1.home, &1.away]))
            |> Enum.reject(&(&1 == ""))
            |> Enum.uniq()
            |> Enum.sort()

          # The annual pending list is the Clausura's: the Apertura is over.
          played =
            if competition == :anual, do: Map.get(results.clausura, name, []), else: matches

          {competition,
           %{standings: rows, results: matches, next_games: pending_pairings(teams, played)}}
        end)

      %{name: name, competitions: competitions}
    end)
  end

  defp category_number(name) do
    case Regex.replace(~r/[^0-9]/, name, "") do
      "" -> 0
      digits -> String.to_integer(digits)
    end
  end

  @doc "Every pairing of `teams` (in order) that has no result yet; one meeting per competition."
  def pending_pairings(teams, results) do
    played = MapSet.new(results, &Cells.pair_key(&1.home, &1.away))

    for {home, i} <- Enum.with_index(teams),
        {away, j} <- Enum.with_index(teams),
        i < j,
        not MapSet.member?(played, Cells.pair_key(home, away)),
        do: %{home: home, away: away}
  end
end
