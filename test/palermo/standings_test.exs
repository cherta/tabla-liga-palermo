defmodule Palermo.StandingsTest do
  use ExUnit.Case, async: true

  alias Palermo.Standings

  defp result(home, home_goals, away_goals, away),
    do: %{home: home, away: away, home_goals: home_goals, away_goals: away_goals}

  defp order(table), do: Enum.map(table, & &1.team)

  test "a win is worth 2 points and a draw 1" do
    table = Standings.compute(["A", "B", "C"], [result("A", 2, 0, "B"), result("B", 1, 1, "C")])

    assert [
             %{team: "A", points: 2, won: 1},
             %{team: "C", points: 1, drawn: 1},
             %{team: "B", points: 1, lost: 1}
           ] =
             table

    assert Enum.map(table, & &1.position) == [1, 2, 3]
  end

  test "teams without results are listed with zeros" do
    assert [%{team: "A"}, %{team: "Z", played: 0, points: 0}] =
             Standings.compute(["Z", "A"], [result("A", 1, 0, "X")])
             |> Enum.reject(&(&1.team == "X"))
  end

  test "ties break on goal difference, then goals for" do
    results = [result("A", 3, 1, "X"), result("B", 2, 0, "X"), result("C", 1, 0, "X")]
    # A and B both +2: A scored more. C is +1.
    assert order(Standings.compute(["A", "B", "C", "X"], results)) == ["A", "B", "C", "X"]
  end

  test "then head-to-head between the tied teams, then name" do
    results = [
      result("A", 1, 0, "X"),
      result("B", 1, 0, "Y"),
      result("B", 0, 0, "A"),
      result("C", 1, 0, "Z")
    ]

    # A and B tie on 3 points, +1 and 1 goal, and drew each other: name decides.
    assert order(Standings.compute(~w(A B C X Y Z), results)) |> Enum.take(3) == ["A", "B", "C"]

    results = [result("A", 2, 0, "X"), result("B", 2, 1, "A"), result("B", 0, 0, "Y")]
    # A and B: 2 points, +1, 2 goals. B beat A.
    assert order(Standings.compute(~w(A B X Y), results)) |> Enum.take(2) == ["B", "A"]
  end

  test "the general table sums category tables" do
    first = Standings.compute(["A", "B"], [result("A", 1, 0, "B")])
    second = Standings.compute(["A", "B"], [result("A", 0, 3, "B")])

    assert [
             %{team: "B", points: 2, goals_for: 3, played: 2},
             %{team: "A", points: 2, goal_difference: -2}
           ] =
             Standings.general([first, second])
  end

  test "comparing reports stat differences and teams missing from the official table" do
    computed =
      Standings.compute(["A", "B", "C"], [result("A", 1, 0, "B"), result("C", 1, 1, "B")])

    official =
      computed
      |> Enum.reject(&(&1.team == "C"))
      |> Enum.map(&if(&1.team == "A", do: %{&1 | points: 1}, else: &1))

    assert Standings.compare(official, computed) == [
             %{team: "A", field: :points, official: 1, computed: 2},
             %{team: "C", missing_from: :official}
           ]
  end
end
