defmodule Palermo.Standings do
  @moduledoc """
  Computes tables from results: 2 points per win, 1 per draw. Ties break on
  goal difference, then goals for, then head-to-head among the tied teams
  (points, then goal difference), then name.

  The league publishes no tiebreak rule, and its sheet is only consistent up to
  goal difference; official tables also carry sanctions. Computed tables are for
  projections and for checking the official ones, not a replacement for them.
  """

  @stats [:played, :won, :drawn, :lost, :goals_for, :goals_against, :points, :goal_difference]

  def stats, do: @stats

  @doc "A category table. `teams` lists teams that appear even without results."
  def compute(teams, results) do
    base = Map.new(teams, &{&1, empty(&1)})

    results
    |> Enum.reduce(base, fn match, table ->
      table
      |> record(match.home, match.home_goals, match.away_goals)
      |> record(match.away, match.away_goals, match.home_goals)
    end)
    |> Map.values()
    |> rank(results)
  end

  @doc "A general table: each team's rows summed across category tables."
  def general(tables) do
    tables
    |> List.flatten()
    |> Enum.group_by(& &1.team)
    |> Enum.map(fn {team, rows} ->
      Enum.reduce(rows, empty(team), fn row, acc ->
        Map.merge(acc, Map.take(row, @stats), fn _k, a, b -> a + b end)
      end)
    end)
    |> rank([])
  end

  @doc """
  Differences between an official and a computed table, as maps with `:team`
  and either `:field`, `:official` and `:computed`, or `:missing_from`.
  """
  def compare(official, computed) do
    computed_by_team = Map.new(computed, &{&1.team, &1})
    official_teams = MapSet.new(official, & &1.team)

    stat_differences =
      for row <- official,
          other = computed_by_team[row.team] || empty(row.team),
          field <- @stats,
          Map.fetch!(row, field) != Map.fetch!(other, field),
          do: %{
            team: row.team,
            field: field,
            official: Map.fetch!(row, field),
            computed: Map.fetch!(other, field)
          }

    missing =
      for row <- computed,
          not MapSet.member?(official_teams, row.team),
          row.played > 0,
          do: %{team: row.team, missing_from: :official}

    stat_differences ++ missing
  end

  defp empty(team), do: @stats |> Map.new(&{&1, 0}) |> Map.put(:team, team)

  defp record(table, team, scored, conceded) do
    points =
      cond do
        scored > conceded -> %{won: 1, points: 2}
        scored == conceded -> %{drawn: 1, points: 1}
        true -> %{lost: 1}
      end

    Map.update(
      table,
      team,
      add(empty(team), scored, conceded, points),
      &add(&1, scored, conceded, points)
    )
  end

  defp add(row, scored, conceded, outcome) do
    %{
      row
      | played: row.played + 1,
        won: row.won + Map.get(outcome, :won, 0),
        drawn: row.drawn + Map.get(outcome, :drawn, 0),
        lost: row.lost + Map.get(outcome, :lost, 0),
        goals_for: row.goals_for + scored,
        goals_against: row.goals_against + conceded,
        points: row.points + Map.get(outcome, :points, 0),
        goal_difference: row.goal_difference + scored - conceded
    }
  end

  defp rank(rows, results) do
    rows
    |> Enum.group_by(&{&1.points, &1.goal_difference, &1.goals_for})
    |> Enum.sort_by(fn {{points, difference, goals_for}, _} ->
      {-points, -difference, -goals_for}
    end)
    |> Enum.flat_map(fn {_key, tied} -> head_to_head(tied, results) end)
    |> Enum.with_index(1)
    |> Enum.map(fn {row, position} -> Map.put(row, :position, position) end)
  end

  defp head_to_head([row], _results), do: [row]

  defp head_to_head(tied, results) do
    teams = MapSet.new(tied, & &1.team)

    between =
      Enum.filter(results, &(MapSet.member?(teams, &1.home) and MapSet.member?(teams, &1.away)))

    mini = compute_mini(MapSet.to_list(teams), between)

    Enum.sort_by(tied, fn row ->
      h2h = mini[row.team]
      {-h2h.points, -h2h.goal_difference, row.team}
    end)
  end

  defp compute_mini(teams, results) do
    base = Map.new(teams, &{&1, empty(&1)})

    Enum.reduce(results, base, fn match, table ->
      table
      |> record(match.home, match.home_goals, match.away_goals)
      |> record(match.away, match.away_goals, match.home_goals)
    end)
  end
end
