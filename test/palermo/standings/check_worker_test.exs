defmodule Palermo.Standings.CheckWorkerTest do
  use Palermo.DataCase, async: true

  import Palermo.LigaPalermoFixtures
  alias Palermo.Standings.CheckWorker

  test "records where the official tables differ from the results" do
    stub_sheets(Palermo.Ingest.Fetcher)
    {:ok, :changed} = Palermo.Ingest.run(Palermo.Ingest.Sources.fetch!("serie-b"))

    assert :ok = perform_job(CheckWorker, %{division: "serie-b"})

    %{"checked_at" => _, "differences" => differences} =
      Palermo.League.get_division!("serie-b").standings_check

    # The official 2013 Apertura table has Intermezzo one point short of its results.
    assert %{
             "competition" => "apertura",
             "category" => "2013",
             "team" => "INTERMEZZO",
             "field" => "points",
             "official" => 19,
             "computed" => 20
           } in differences

    # Most of the table agrees: every other 2013 Apertura row matches.
    assert differences
           |> Enum.filter(&(&1["competition"] == "apertura" and &1["category"] == "2013"))
           |> Enum.map(& &1["team"])
           |> Enum.uniq() == ["INTERMEZZO", "R.DEL REDUCTO"]
  end
end
