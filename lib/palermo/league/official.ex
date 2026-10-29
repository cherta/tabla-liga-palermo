defmodule Palermo.League.Official do
  @moduledoc """
  Reads a division's imported data back into the document shape built by
  `Palermo.Ingest.Document`, so pages and checks work from the database.
  """

  require Ash.Query
  alias Palermo.Ingest.Document
  alias Palermo.League.{Game, Standing}

  def document(division) do
    Document.assemble(results(division), standings(division))
  end

  defp results(division) do
    games =
      Game
      |> Ash.Query.filter(fixture.division_id == ^division.id)
      |> Ash.Query.load([:category, fixture: [:home_club, :away_club]])
      |> Ash.read!()
      |> Enum.sort_by(& &1.fixture.position)

    Map.new([:apertura, :clausura], fn competition ->
      by_category =
        games
        |> Enum.filter(&(&1.fixture.competition == competition))
        |> Enum.group_by(& &1.category.name, &match/1)

      {competition, by_category}
    end)
  end

  defp match(game) do
    match = %{
      round: game.fixture.round,
      home: game.fixture.home_club.name,
      away: game.fixture.away_club.name,
      home_goals: game.home_goals,
      away_goals: game.away_goals,
      position: game.fixture.position
    }

    if game.details, do: Map.put(match, :details, details(game.details)), else: match
  end

  defp details(stored) do
    score = stored["source_score"]

    %{
      date: stored["date"],
      venue: stored["venue"],
      source_team: stored["source_team"],
      source_score: %{
        home: score["home"],
        away: score["away"],
        home_goals: score["home_goals"],
        away_goals: score["away_goals"]
      },
      goals:
        Enum.map(stored["goals"], &%{team: &1["team"], player: &1["player"], goals: &1["goals"]}),
      note: stored["note"]
    }
  end

  defp standings(division) do
    rows =
      Standing
      |> Ash.Query.filter(division_id == ^division.id)
      |> Ash.Query.sort(:position)
      |> Ash.Query.load([:club, :category])
      |> Ash.read!()

    Map.new(Document.competitions(), fn competition ->
      {general, by_category} =
        rows
        |> Enum.filter(&(&1.competition == competition))
        |> Enum.split_with(&is_nil(&1.category_id))

      {competition,
       %{
         general: Enum.map(general, &row/1),
         by_category: Enum.group_by(by_category, & &1.category.name, &row/1)
       }}
    end)
  end

  defp row(standing) do
    standing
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
    |> Map.put(:team, standing.club.name)
  end
end
