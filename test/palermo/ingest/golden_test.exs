defmodule Palermo.Ingest.GoldenTest do
  use ExUnit.Case, async: true

  import Palermo.LigaPalermoFixtures
  alias Palermo.Ingest.{Document, Legacy, Sources}

  for slug <- ["serie-a", "serie-b"] do
    describe "#{slug}" do
      setup do
        division = Sources.fetch!(unquote(slug))
        urls = Sources.csv_urls(division)

        bodies = %{
          results: body!(urls.results),
          apertura_standings: body!(urls.apertura_standings),
          season_standings: body!(urls.season_standings),
          match_details:
            Enum.map(division.match_detail_sources, &Map.put(&1, :csv, body!(&1.csv_url)))
        }

        actual = bodies |> Document.build() |> Legacy.encode(division)
        %{actual: actual, expected: expected!(unquote(slug))}
      end

      test "matches the legacy division and sources", %{actual: actual, expected: expected} do
        assert actual["division"] == expected["division"]
        assert actual["source"] == expected["source"]
      end

      test "matches the legacy general tables", %{actual: actual, expected: expected} do
        assert actual["generalTables"] == expected["generalTables"]
      end

      test "matches the legacy categories", %{actual: actual, expected: expected} do
        assert Enum.map(actual["categories"], & &1["name"]) ==
                 Enum.map(expected["categories"], & &1["name"])

        for {actual_category, expected_category} <-
              Enum.zip(actual["categories"], expected["categories"]),
            competition <- ~w(apertura clausura anual),
            part <- ~w(standings results nextGames) do
          assert {actual_category["name"], competition, part,
                  actual_category["competitions"][competition][part]} ==
                   {expected_category["name"], competition, part,
                    expected_category["competitions"][competition][part]}
        end
      end
    end
  end
end
