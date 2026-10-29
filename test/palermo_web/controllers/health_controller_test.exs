defmodule PalermoWeb.HealthControllerTest do
  use PalermoWeb.ConnCase, async: true

  test "GET /healthz reports ok once the database answers", %{conn: conn} do
    assert conn |> get(~p"/healthz") |> text_response(200) == "ok"
  end
end
