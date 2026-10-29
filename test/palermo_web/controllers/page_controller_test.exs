defmodule PalermoWeb.PageControllerTest do
  use PalermoWeb.ConnCase, async: true

  test "GET / offers every division", %{conn: conn} do
    document = conn |> get(~p"/") |> html_response(200) |> LazyHTML.from_document()

    assert document |> LazyHTML.query("#pick-serie-a[href='/serie-a']") |> Enum.count() == 1
    assert document |> LazyHTML.query("#pick-serie-b[href='/serie-b']") |> Enum.count() == 1
  end
end
