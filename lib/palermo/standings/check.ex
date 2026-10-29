defmodule Palermo.Standings.Check do
  @moduledoc """
  Compares a division's official tables with tables computed from its results.
  Differences are expected (sanctions, games missing from the results sheet,
  sheet mistakes); they are recorded for review, not corrected.
  """

  alias Palermo.Standings

  @doc "Differences for every competition's category and general tables in a document."
  def differences(document) do
    for competition <- Palermo.Ingest.Document.competitions(),
        {category, official, computed} <- tables(document, competition),
        difference <- Standings.compare(official, computed) do
      Map.merge(difference, %{competition: competition, category: category})
    end
  end

  defp tables(document, competition) do
    categories =
      Enum.map(document.categories, fn category ->
        table = category.competitions[competition]
        teams = Enum.map(table.standings, & &1.team)
        {category.name, table.standings, Standings.compute(teams, table.results)}
      end)

    general = Standings.general(Enum.map(categories, fn {_, _, computed} -> computed end))
    categories ++ [{nil, document.general_tables[competition], general}]
  end
end
