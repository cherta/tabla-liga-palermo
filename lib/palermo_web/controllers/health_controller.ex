defmodule PalermoWeb.HealthController do
  use PalermoWeb, :controller

  def show(conn, _params) do
    Ecto.Adapters.SQL.query!(Palermo.Repo, "SELECT 1")
    text(conn, "ok")
  end
end
