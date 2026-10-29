defmodule PalermoWeb.PageControllerTest do
  use PalermoWeb.ConnCase, async: true

  test "GET / offers every division", %{conn: conn} do
    document = conn |> get(~p"/") |> html_response(200) |> LazyHTML.from_document()

    assert document |> LazyHTML.query("#pick-serie-a[href='/serie-a']") |> Enum.count() == 1
    assert document |> LazyHTML.query("#pick-serie-b[href='/serie-b']") |> Enum.count() == 1
  end

  test "GET / names each division's leader once imported", %{conn: conn} do
    Palermo.LigaPalermoFixtures.stub_sheets(Palermo.Ingest.Fetcher)
    {:ok, :changed} = Palermo.Ingest.run(Palermo.Ingest.Sources.fetch!("serie-b"))

    document = conn |> get(~p"/") |> html_response(200) |> LazyHTML.from_document()

    assert document |> LazyHTML.query("#pick-serie-b strong") |> LazyHTML.text() |> String.trim() ==
             "EXPLORADORES"
  end
end
