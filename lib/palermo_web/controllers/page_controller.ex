defmodule PalermoWeb.PageController do
  use PalermoWeb, :controller

  def home(conn, _params) do
    divisions =
      Enum.map(Palermo.Ingest.Sources.divisions(), &Map.take(&1, [:slug, :name, :season]))

    render(conn, :home, divisions: divisions, page_title: "Tablas 2026", canonical_path: "/")
  end
end
