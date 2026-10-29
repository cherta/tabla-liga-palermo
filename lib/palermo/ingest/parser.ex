defmodule Palermo.Ingest.Parser do
  @moduledoc """
  Parses the league's published sheet layouts into plain maps. This is a port of
  `legacy/scripts/update-data.mjs`; `Palermo.Ingest.GoldenTest` holds it to the
  legacy output.

  Results are one row per club with a goals column per category, so two
  consecutive rows form one club-vs-club fixture. Standings sit side by side, one
  block of columns per category.
  """

  import Palermo.Ingest.Cells

  @categories ~w(2021 2020 2019 2018 2017 2016 2015 2014 2013 SUB13 SUB11 F13 F11)
  @stat_fields [
    :played,
    :won,
    :drawn,
    :lost,
    :goals_for,
    :goals_against,
    :points,
    :goal_difference
  ]

  @doc """
  Returns `%{apertura: %{category => [match]}, clausura: ...}` in sheet order.
  Each match carries the `:position` of its fixture within the sheet.
  """
  def parse_results(rows) do
    rows
    |> Enum.map(fn row -> Enum.map(row, &clean/1) end)
    |> results(%{competition: :apertura, round: nil, headers: [], position: 0}, %{
      apertura: %{},
      clausura: %{}
    })
    |> Map.new(fn {competition, by_category} ->
      {competition,
       Map.new(by_category, fn {category, matches} -> {category, Enum.reverse(matches)} end)}
    end)
  end

  defp results([], _state, acc), do: acc

  defp results([row | rest], state, acc) do
    cond do
      heading = Enum.find(row, &Regex.match?(~r/Resultados Torneo (Apertura|Clausura)/i, &1)) ->
        competition = if Regex.match?(~r/Clausura/i, heading), do: :clausura, else: :apertura
        results(rest, %{state | competition: competition, round: nil, headers: []}, acc)

      round = Enum.find(row, &Regex.match?(~r/\A[0-9]+ª fecha\z/iu, &1)) ->
        headers =
          row
          |> Enum.with_index()
          |> Enum.map(fn {cell, index} -> {normalize_category(cell), index} end)
          |> Enum.filter(fn {category, _} -> category in @categories end)

        results(rest, %{state | round: round, headers: headers}, acc)

      is_nil(state.round) or state.headers == [] ->
        results(rest, state, acc)

      true ->
        next_row = List.first(rest)
        home = normalize_team(Enum.at(row, 2))
        away = normalize_team(next_row && Enum.at(next_row, 2))

        if home != "" and away != "" and team_name?(home) and team_name?(away) do
          acc =
            Enum.reduce(state.headers, acc, &add_result(&1, &2, row, next_row, home, away, state))

          results(tl(rest), %{state | position: state.position + 1}, acc)
        else
          results(rest, state, acc)
        end
    end
  end

  defp add_result({category, index}, acc, row, next_row, home, away, state) do
    home_goals = to_number(Enum.at(row, index))
    away_goals = to_number(Enum.at(next_row, index))

    if is_nil(home_goals) or is_nil(away_goals) do
      acc
    else
      match = %{
        round: state.round,
        home: home,
        away: away,
        home_goals: home_goals,
        away_goals: away_goals,
        position: state.position
      }

      update_in(acc, [state.competition, Access.key(category, [])], &[match | &1])
    end
  end

  @doc "Parses the Apertura tab: one block per category plus the general table."
  def parse_standings(rows) do
    {by_category, general, _active, _general?} =
      Enum.reduce(rows, {%{}, [], [], false}, fn source_row,
                                                 {by_category, general, active, general?} ->
        row = Enum.map(source_row, &clean/1)

        markers =
          row
          |> Enum.with_index()
          |> Enum.map(fn {cell, index} ->
            {normalize_category(Regex.replace(~r/\ACategoria\s+/iu, cell, "")), index}
          end)
          |> Enum.filter(fn {category, _} ->
            Regex.match?(~r/\A[0-9]{4}\z/, category) or Regex.match?(~r/\ASUB[0-9]+\z/, category)
          end)

        cond do
          markers != [] ->
            by_category =
              Enum.reduce(markers, by_category, fn {category, _}, acc ->
                Map.put_new(acc, category, [])
              end)

            {by_category, general, markers, false}

          Enum.any?(row, &Regex.match?(~r/TABLA GENERAL/i, &1)) ->
            {by_category, general, [], true}

          general? ->
            {by_category, prepend(general, standing_at(row, 2, false)), active, true}

          true ->
            by_category =
              Enum.reduce(active, by_category, fn {category, index}, acc ->
                Map.update!(acc, category, &prepend(&1, standing_at(row, index, false)))
              end)

            {by_category, general, active, false}
        end
      end)

    %{
      by_category: Map.new(by_category, fn {category, rows} -> {category, position(rows)} end),
      general: position(general)
    }
  end

  @doc "Parses the Clausura tab, which also carries the annual tables."
  def parse_season_standings(rows) do
    empty = %{by_category: %{}, general: []}

    {parsed, _active} =
      Enum.reduce(rows, {%{clausura: empty, anual: empty}, []}, fn source_row, {parsed, active} ->
        row = Enum.map(source_row, &clean/1)
        markers = row |> Enum.with_index() |> Enum.flat_map(&season_marker/1)

        if markers != [] do
          parsed =
            Enum.reduce(markers, parsed, fn
              {_, nil, _}, acc ->
                acc

              {competition, category, _}, acc ->
                update_in(acc, [competition, :by_category], &Map.put_new(&1, category, []))
            end)

          {parsed, markers}
        else
          parsed =
            Enum.reduce(active, parsed, fn {competition, category, index}, acc ->
              case standing_at(row, index, true) do
                nil ->
                  acc

                standing when is_nil(category) ->
                  update_in(acc, [competition, :general], &[standing | &1])

                standing ->
                  update_in(acc, [competition, :by_category, category], &[standing | &1])
              end
            end)

          {parsed, active}
        end
      end)

    Map.new(parsed, fn {competition, %{by_category: by_category, general: general}} ->
      {competition,
       %{
         by_category: Map.new(by_category, fn {category, rows} -> {category, position(rows)} end),
         general: position(general)
       }}
    end)
  end

  defp season_marker({cell, index}) do
    cond do
      match = Regex.run(~r/\A(CLAUSURA|GENERAL).*Cat\.\s*([0-9]{4}|SUB[0-9]+)\z/iu, cell) ->
        [_, kind, category] = match
        competition = if String.upcase(kind) == "CLAUSURA", do: :clausura, else: :anual
        [{competition, normalize_category(category), index}]

      Regex.match?(~r/Tabla General Clausura/i, cell) ->
        [{:clausura, nil, index}]

      Regex.match?(~r/Tabla General\s+Anual/i, cell) ->
        [{:anual, nil, index}]

      true ->
        []
    end
  end

  defp standing_at(row, start, include_empty?) do
    team = normalize_team(Enum.at(row, start))
    values = row |> Enum.slice(start + 1, 8) |> Enum.map(&to_number/1)

    cond do
      team == "" or not team_name?(team) -> nil
      length(values) < 8 or Enum.any?(values, &is_nil/1) -> nil
      not include_empty? and empty_standing?(values) -> nil
      true -> @stat_fields |> Enum.zip(values) |> Map.new() |> Map.put(:team, team)
    end
  end

  defp empty_standing?([played, _won, _drawn, _lost, goals_for, goals_against, points, _gd]),
    do: played == 0 and points == 0 and goals_for == 0 and goals_against == 0

  defp prepend(rows, nil), do: rows
  defp prepend(rows, standing), do: [standing | rows]

  # Rows were accumulated in reverse. Keep the first row per team, then order by
  # points and goal difference; the sort is stable, so sheet order breaks ties.
  defp position(reversed_rows) do
    reversed_rows
    |> Enum.reverse()
    |> Enum.uniq_by(& &1.team)
    |> Enum.sort_by(&{-&1.points, -&1.goal_difference})
    |> Enum.with_index(1)
    |> Enum.map(fn {row, position} -> Map.put(row, :position, position) end)
  end

  @doc """
  Parses a team's own results sheet (date, venue, scorers). Returns detail
  entries by competition and category, matched to league results later.
  """
  def parse_match_details(sources) do
    Enum.reduce(sources, %{apertura: %{}, clausura: %{}}, fn source, acc ->
      category = normalize_category(source.category)
      source_team = normalize_external_team(source.team)
      rows = Palermo.Ingest.CSV.parse(source.csv)

      case Enum.find_index(rows, fn row ->
             Enum.any?(row, &Regex.match?(~r/\AFecha\z/i, clean(&1)))
           end) do
        nil ->
          acc

        header_index ->
          headers = rows |> Enum.at(header_index) |> Enum.map(&String.downcase(clean(&1)))
          index = fn name -> Enum.find_index(headers, &(&1 == name)) end

          indexes = %{
            date: index.("fecha"),
            venue: index.("cancha"),
            home: index.("local"),
            away: index.("visitante"),
            scorers: index.("goles"),
            tournament: index.("torneo")
          }

          if Enum.any?([:date, :home, :away, :scorers, :tournament], &is_nil(indexes[&1])) do
            acc
          else
            rows
            |> Enum.drop(header_index + 1)
            |> Enum.map(fn row -> Enum.map(row, &clean/1) end)
            |> Enum.reduce(acc, &add_detail(&1, &2, indexes, category, source_team))
          end
      end
    end)
    |> Map.new(fn {competition, by_category} ->
      {competition,
       Map.new(by_category, fn {category, details} -> {category, Enum.reverse(details)} end)}
    end)
  end

  defp add_detail(row, acc, indexes, category, source_team) do
    at = fn key, offset -> if indexes[key], do: Enum.at(row, indexes[key] + offset) end

    competition = competition_from(at.(:tournament, 0))
    home = normalize_external_team(at.(:home, 0))
    away = normalize_external_team(at.(:away, 0))
    home_goals = to_number(at.(:home, 1))
    away_goals = to_number(at.(:away, 1))

    cond do
      Enum.all?(row, &(&1 == "")) ->
        acc

      is_nil(competition) ->
        acc

      home == "" or away == "" or is_nil(home_goals) or is_nil(away_goals) ->
        acc

      home != source_team and away != source_team ->
        acc

      true ->
        team_goals = if home == source_team, do: home_goals, else: away_goals
        {goals, note} = parse_scorers(at.(:scorers, 0), source_team, team_goals)

        detail = %{
          home: home,
          away: away,
          home_goals: home_goals,
          away_goals: away_goals,
          details: %{
            date: normalize_date(at.(:date, 0)),
            venue: normalize_team(at.(:venue, 0)),
            source_team: source_team,
            source_score: %{
              home: home,
              away: away,
              home_goals: home_goals,
              away_goals: away_goals
            },
            goals: goals,
            note: note
          }
        }

        update_in(acc, [competition, Access.key(category, [])], &[detail | &1])
    end
  end

  defp competition_from(value) do
    cond do
      Regex.match?(~r/\AApertura\z/i, value || "") -> :apertura
      Regex.match?(~r/\AClausura\z/i, value || "") -> :clausura
      true -> nil
    end
  end

  # "2 Juan, 1 Pedro" lists scorers; free text is kept as a note when the team scored.
  defp parse_scorers(value, team, expected_goals) do
    text = clean(value)

    goals =
      for part <- String.split(text, ","),
          [_, count, player] <- [Regex.run(~r/\A([0-9]+)\s*(.+)\z/u, clean(part))] do
        %{team: team, player: clean(player), goals: String.to_integer(count)}
      end

    cond do
      text == "" -> {[], nil}
      goals != [] -> {goals, nil}
      expected_goals > 0 -> {[], text}
      true -> {[], nil}
    end
  end

  @doc """
  Attaches team-sheet details to league results with the same teams. The same
  score wins; otherwise a lone pairing in that category is taken.
  """
  def merge_match_details(results_by_category, details_by_category) do
    Enum.reduce(details_by_category, results_by_category, fn {category, details}, acc ->
      matches = Map.get(acc, category, [])

      merged =
        Enum.reduce(details, matches, fn detail, matches ->
          candidates =
            matches
            |> Enum.with_index()
            |> Enum.filter(fn {match, _} ->
              pair_key(match.home, match.away) == pair_key(detail.home, detail.away)
            end)

          target =
            Enum.find(candidates, fn {match, _} -> same_score?(match, detail) end) ||
              if(length(candidates) == 1, do: hd(candidates))

          case target do
            {_, index} -> List.update_at(matches, index, &Map.put(&1, :details, detail.details))
            nil -> matches
          end
        end)

      if Map.has_key?(acc, category), do: Map.put(acc, category, merged), else: acc
    end)
  end

  defp same_score?(match, detail) do
    (match.home == detail.home and match.away == detail.away and
       match.home_goals == detail.home_goals and match.away_goals == detail.away_goals) or
      (match.home == detail.away and match.away == detail.home and
         match.home_goals == detail.away_goals and match.away_goals == detail.home_goals)
  end
end
