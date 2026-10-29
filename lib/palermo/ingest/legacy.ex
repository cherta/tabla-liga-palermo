defmodule Palermo.Ingest.Legacy do
  @moduledoc """
  Encodes a built document in the legacy site's JSON shape (`legacy/src/types.ts`),
  so the port can be compared with the Node scraper's output.
  """

  alias Palermo.Ingest.Sources

  def encode(document, division) do
    csv = Sources.csv_urls(division)
    pdf = Sources.pdf_urls(division)

    %{
      "division" => division.name,
      "source" => %{
        "pageUrl" => division.page_url,
        "resultsPdfUrl" => pdf.results,
        "standingsPdfUrls" => %{
          "apertura" => pdf.apertura_standings,
          "clausura" => pdf.season_standings,
          "anual" => pdf.season_standings
        },
        "resultsCsvUrl" => csv.results,
        "standingsCsvUrls" => %{
          "apertura" => csv.apertura_standings,
          "clausura" => csv.season_standings,
          "anual" => csv.season_standings
        },
        "matchDetailCsvUrls" => Enum.map(division.match_detail_sources, & &1.csv_url)
      },
      "generalTables" =>
        by_competition(document.general_tables, &Enum.map(&1, fn row -> standing(row) end)),
      "categories" =>
        Enum.map(document.categories, fn category ->
          %{
            "name" => category.name,
            "competitions" =>
              by_competition(category.competitions, fn table ->
                %{
                  "standings" => Enum.map(table.standings, &standing/1),
                  "results" => Enum.map(table.results, &match/1),
                  "nextGames" =>
                    Enum.map(table.next_games, &%{"home" => &1.home, "away" => &1.away})
                }
              end)
          }
        end)
    }
  end

  defp by_competition(map, fun),
    do: Map.new(map, fn {competition, value} -> {Atom.to_string(competition), fun.(value)} end)

  defp standing(row) do
    %{
      "position" => row.position,
      "team" => row.team,
      "played" => row.played,
      "won" => row.won,
      "drawn" => row.drawn,
      "lost" => row.lost,
      "goalsFor" => row.goals_for,
      "goalsAgainst" => row.goals_against,
      "points" => row.points,
      "goalDifference" => row.goal_difference
    }
  end

  defp match(match) do
    base = %{
      "round" => match.round,
      "home" => match.home,
      "away" => match.away,
      "homeGoals" => match.home_goals,
      "awayGoals" => match.away_goals
    }

    case match do
      %{details: details} -> Map.put(base, "details", details(details))
      _ -> base
    end
  end

  defp details(details) do
    score = details.source_score

    %{
      "date" => details.date,
      "venue" => details.venue,
      "sourceTeam" => details.source_team,
      "sourceScore" => %{
        "home" => score.home,
        "away" => score.away,
        "homeGoals" => score.home_goals,
        "awayGoals" => score.away_goals
      },
      "goals" =>
        Enum.map(details.goals, &%{"team" => &1.team, "player" => &1.player, "goals" => &1.goals}),
      "note" => details.note
    }
  end
end
