defmodule Palermo.League.KitsTest do
  use Palermo.DataCase, async: true

  import Palermo.LigaPalermoFixtures

  require Ash.Query

  alias Palermo.League.{Club, Kits}

  setup do
    stub_sheets(Palermo.Ingest.Fetcher)
    {:ok, :changed} = Palermo.Ingest.run(Palermo.Ingest.Sources.fetch!("serie-b"))
    :ok
  end

  defp club!(name), do: Club |> Ash.Query.filter(name == ^name) |> Ash.read_one!()

  test "the import gives clubs their known kit and leaves the rest unknown" do
    assert %{style: :sash, colors: ["#c8102e", "#1d3f8f", "#ffffff"]} =
             Kits.kit(club!("EXPLORADORES"))

    assert Kits.kit(club!("TERREMOTO")) == nil
  end

  test "an edited kit survives later imports" do
    edited =
      Palermo.League.update_club_kit!(club!("EXPLORADORES"), %{
        kit_style: :stripes,
        primary_color: "#000000",
        secondary_color: "#ffffff",
        third_color: nil
      })

    assert Kits.fill_missing(edited.division_id) == 0
    assert %{style: :stripes, colors: ["#000000", "#ffffff"]} = Kits.kit(club!("EXPLORADORES"))
  end

  test "kit colours must be hex colours, and a style needs a primary colour" do
    club = club!("TERREMOTO")

    assert {:error, %Ash.Error.Invalid{}} =
             Palermo.League.update_club_kit(club, %{kit_style: :solid, primary_color: "rojo"})

    assert {:error, %Ash.Error.Invalid{}} =
             Palermo.League.update_club_kit(club, %{kit_style: :solid})

    assert {:ok, _club} =
             Palermo.League.update_club_kit(club, %{kit_style: :hoops, primary_color: "#E8473C"})
  end
end
