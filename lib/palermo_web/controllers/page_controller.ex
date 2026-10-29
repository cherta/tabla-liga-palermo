defmodule PalermoWeb.PageController do
  use PalermoWeb, :controller

  alias Palermo.League.Board

  def home(conn, _params) do
    divisions =
      for config <- Palermo.Ingest.Sources.divisions() do
        summary = Board.summary(config.slug)

        leader =
          summary && summary.default_competition &&
            config.slug |> Board.general(summary.default_competition) |> List.first()

        %{
          slug: config.slug,
          name: config.name,
          checked_at: summary && summary.checked_at,
          competition: summary && summary.default_competition,
          leader: leader,
          leader_kit: leader && summary.kits[leader.team]
        }
      end

    render(conn, :home, divisions: divisions, page_title: "Tablas 2026", canonical_path: "/")
  end
end
