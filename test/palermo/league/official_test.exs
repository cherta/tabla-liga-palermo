defmodule Palermo.League.OfficialTest do
  use Palermo.DataCase, async: true

  import Palermo.LigaPalermoFixtures
  alias Palermo.Ingest.{Legacy, Sources}

  setup do
    stub_sheets(Palermo.Ingest.Fetcher)
    :ok
  end

  for slug <- ["serie-a", "serie-b"] do
    test "#{slug} reads back from the database exactly as the legacy scraper built it" do
      config = Sources.fetch!(unquote(slug))
      {:ok, :changed} = Palermo.Ingest.run(config)

      actual =
        unquote(slug)
        |> Palermo.League.get_division!()
        |> Palermo.League.Official.document()
        |> Legacy.encode(config)

      expected = expected!(unquote(slug))
      assert actual["generalTables"] == expected["generalTables"]
      assert actual["categories"] == expected["categories"]
    end
  end
end
