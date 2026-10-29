defmodule PalermoWeb.DivisionLiveTest do
  use PalermoWeb.ConnCase, async: true

  import Phoenix.LiveViewTest
  import Palermo.LigaPalermoFixtures

  setup do
    stub_sheets(Palermo.Ingest.Fetcher)
    :ok
  end

  defp import!(slug),
    do: {:ok, :changed} = Palermo.Ingest.run(Palermo.Ingest.Sources.fetch!(slug))

  test "says the tables are on their way before the first import", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/serie-b")

    assert has_element?(view, "#not-imported")
    refute has_element?(view, "#table-panel")
  end

  test "refreshes when an import lands", %{conn: conn} do
    {:ok, view, _html} = live(conn, ~p"/serie-b")
    import!("serie-b")

    send(view.pid, {:board_updated, "serie-b"})

    assert has_element?(view, "#general-rows #general-exploradores")
    refute has_element?(view, "#not-imported")
  end

  test "opens on the current competition's general table", %{conn: conn} do
    import!("serie-b")
    {:ok, view, _html} = live(conn, ~p"/serie-b")

    assert has_element?(view, "#table-tabs-general[aria-current]")
    assert has_element?(view, "#competition-tabs-clausura[aria-current]")
    assert has_element?(view, "#general-rows #general-exploradores")
    assert has_element?(view, "#updated-at", "Actualizado")
  end

  test "switches category and competition through the URL", %{conn: conn} do
    import!("serie-b")
    {:ok, view, _html} = live(conn, ~p"/serie-b")

    view |> element("#table-tabs-2018") |> render_click()
    assert_patch(view, ~p"/serie-b?#{%{categoria: "2018", torneo: "clausura"}}")
    assert has_element?(view, "#team-rows #team-exploradores")

    view |> element("#competition-tabs-apertura") |> render_click()
    assert_patch(view, ~p"/serie-b?#{%{categoria: "2018", torneo: "apertura"}}")
    assert has_element?(view, "#table-tabs-2018[aria-current]")
  end

  test "a team row opens its sheet, with scorer details where published", %{conn: conn} do
    import!("serie-b")
    {:ok, view, _html} = live(conn, ~p"/serie-b?#{%{categoria: "2018", torneo: "apertura"}}")
    refute has_element?(view, "#team-sheet")

    view |> element("#team-rows #team-exploradores a") |> render_click()

    assert_patch(
      view,
      ~p"/serie-b?#{[categoria: "2018", torneo: "apertura", equipo: "exploradores"]}"
    )

    assert has_element?(view, "#team-sheet-title", "EXPLORADORES")
    assert has_element?(view, "#team-played details[id^='match-exploradores-']", "Goles de")
    assert has_element?(view, "#team-pending")

    view |> element("#team-sheet-close") |> render_click()
    assert_patch(view, ~p"/serie-b?#{%{categoria: "2018", torneo: "apertura"}}")
    refute has_element?(view, "#team-sheet")
  end

  test "a club on the general table shows its points per category", %{conn: conn} do
    import!("serie-b")
    {:ok, view, _html} = live(conn, ~p"/serie-b?#{[torneo: "clausura", equipo: "exploradores"]}")

    assert has_element?(view, "#team-sheet-title", "EXPLORADORES")
    view |> element("#club-category-2018") |> render_click()

    assert_patch(
      view,
      ~p"/serie-b?#{[categoria: "2018", torneo: "clausura", equipo: "exploradores"]}"
    )

    assert has_element?(view, "#team-played")
  end

  test "an unknown team leaves the sheet closed", %{conn: conn} do
    import!("serie-b")
    {:ok, view, _html} = live(conn, ~p"/serie-b?#{[torneo: "clausura", equipo: "nadie"]}")

    assert has_element?(view, "#general-rows #general-exploradores")
    refute has_element?(view, "#team-sheet")
  end

  test "falls back to the general table and current competition for unknown params", %{conn: conn} do
    import!("serie-b")
    {:ok, view, _html} = live(conn, ~p"/serie-b?#{%{categoria: "1999", torneo: "verano"}}")

    assert has_element?(view, "#table-tabs-general[aria-current]")
    assert has_element?(view, "#competition-tabs-clausura[aria-current]")
  end

  test "unknown divisions are not found", %{conn: conn} do
    assert_raise PalermoWeb.NotFoundError, fn -> live(conn, ~p"/serie-z") end
  end
end
