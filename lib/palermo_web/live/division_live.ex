defmodule PalermoWeb.DivisionLive do
  @moduledoc """
  A division's tables. `?categoria=` picks the general table (default) or a
  category, `?torneo=` the competition (default: the current one), and
  `?equipo=` opens a team's sheet over the table. Refreshes when an import
  lands.
  """

  use PalermoWeb, :live_view

  import PalermoWeb.LeagueComponents
  alias Palermo.League.Board

  @impl true
  def mount(%{"division" => slug}, _session, socket) do
    config = Palermo.Ingest.Sources.find(slug) || raise PalermoWeb.NotFoundError
    if connected?(socket), do: Phoenix.PubSub.subscribe(Palermo.PubSub, Board.topic(slug))

    divisions = Enum.map(Palermo.Ingest.Sources.divisions(), &Map.take(&1, [:slug, :name]))

    {:ok,
     socket
     |> assign(
       slug: slug,
       name: config.name,
       divisions: divisions,
       page_title: "#{config.name} #{config.season}",
       page_description:
         "Tabla de posiciones, resultados y partidos pendientes de #{config.name} #{config.season} Liga Palermo.",
       canonical_path: "/#{slug}",
       theme_color: theme_color(slug),
       loaded: nil
     )
     |> stream_configure(:rows, dom_id: & &1.id)}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    {:noreply, socket |> assign(params: params) |> load()}
  end

  @impl true
  def handle_info({:board_updated, _slug}, socket),
    do: {:noreply, socket |> assign(loaded: nil) |> load()}

  defp load(socket) do
    %{slug: slug, params: params} = socket.assigns
    summary = Board.summary(slug)
    categories = if summary, do: summary.categories, else: []
    table = if params["categoria"] in categories, do: params["categoria"], else: "general"
    default = if summary, do: summary.default_competition, else: :clausura

    competition =
      Enum.find(Keyword.keys(competitions()), default, &(Atom.to_string(&1) == params["torneo"]))

    entries =
      cond do
        is_nil(summary) -> []
        table == "general" -> general_entries(Board.general(slug, competition))
        true -> team_entries(Board.category(slug, table, competition))
      end

    socket =
      assign(socket,
        summary: summary,
        table: table,
        competition: competition,
        categories: categories,
        close_path: table_path(slug, table, competition),
        sheet:
          sheet(%{slug: slug, summary: summary}, entries, table, competition, params["equipo"])
      )

    # Opening or closing a sheet keeps the table; only a new table re-streams it.
    if socket.assigns.loaded == {table, competition} do
      socket
    else
      entries =
        Enum.map(entries, &Map.put(&1, :path, table_path(slug, table, competition, &1.slug)))

      socket
      |> assign(loaded: {table, competition})
      |> stream(:rows, entries, reset: true)
    end
  end

  defp sheet(_division, _entries, _table, _competition, nil), do: nil

  defp sheet(division, entries, "general", competition, team) do
    with %{row: row} <- Enum.find(entries, &(&1.slug == team)) do
      %{
        kind: :club,
        row: row,
        context: "Tabla general del #{competition_label(competition)}",
        categories:
          for name <- division.summary.categories do
            category_row =
              division.slug
              |> Board.category(name, competition)
              |> Map.fetch!(:standings)
              |> Enum.find(&(team_slug(&1.team) == team))

            %{
              name: name,
              row: category_row,
              path: table_path(division.slug, name, competition, team)
            }
          end
      }
    end
  end

  defp sheet(_division, entries, category, competition, team) do
    with %{row: row} = entry <- Enum.find(entries, &(&1.slug == team)) do
      %{
        kind: :team,
        row: row,
        entry: entry,
        context: "Categoría #{category}, #{competition_label(competition)}"
      }
    end
  end

  defp table_heading("general", :anual), do: "Tabla general anual"

  defp table_heading("general", competition),
    do: "Tabla general del #{competition_name(competition)}"

  defp table_heading(category, :anual), do: "Categoría #{category}, tabla anual"

  defp table_heading(category, competition),
    do: "Categoría #{category} del #{competition_name(competition)}"

  defp competition_label(:anual), do: "año"
  defp competition_label(competition), do: competition_name(competition)

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} theme={@slug}>
      <.division_band
        name={@name}
        slug={@slug}
        divisions={@divisions}
        checked_at={@summary && @summary.checked_at}
      />

      <main class="mx-auto w-full max-w-2xl px-2 pb-[calc(9.5rem+env(safe-area-inset-bottom))]">
        <%= if @summary do %>
          <section
            id="table-panel"
            aria-labelledby="table-title"
            class="relative -mt-4 overflow-hidden rounded-[1.4rem] bg-white pb-1 shadow-[0_1px_0_var(--color-line),0_14px_34px_-22px_rgb(15_42_77/0.45)]"
          >
            <header class="px-4 pt-4 pb-3">
              <h2 id="table-title" class="text-[1.45rem] leading-tight font-bold">
                {table_heading(@table, @competition)}
              </h2>
              <p class="mt-0.5 text-[0.92rem] text-muted">
                {if @table == "general",
                  do: "Suma los puntos de todas las categorías. Tocá un club para ver el detalle.",
                  else: "Tocá un equipo para ver sus partidos."}
              </p>
            </header>

            <.standings
              id={if @table == "general", do: "general-rows", else: "team-rows"}
              rows={@streams.rows}
            />
          </section>

          <footer class="px-3 pt-6 text-[0.9rem] text-muted">
            <p>Datos de las planillas oficiales de la liga.</p>
            <ul class="mt-2 flex flex-wrap gap-x-4 gap-y-1.5 font-semibold text-navy">
              <li>
                <a href={@summary.sources.page} class="underline-offset-3 hover:underline">Página de la serie</a>
              </li>
              <li>
                <a href={@summary.sources.results_pdf} class="underline-offset-3 hover:underline">Resultados (PDF)</a>
              </li>
              <li>
                <a href={@summary.sources.apertura_pdf} class="underline-offset-3 hover:underline">Apertura (PDF)</a>
              </li>
              <li>
                <a href={@summary.sources.season_pdf} class="underline-offset-3 hover:underline">Clausura y anual (PDF)</a>
              </li>
            </ul>
          </footer>

          <.dock
            competition={@competition}
            competition_tabs={
              Enum.map(competitions(), fn {key, label} ->
                {key, label, table_path(@slug, @table, key)}
              end)
            }
            table={@table}
            table_tabs={
              [{"general", "General", table_path(@slug, "general", @competition)}] ++
                Enum.map(@categories, &{&1, &1, table_path(@slug, &1, @competition)})
            }
          />

          <.team_sheet :if={@sheet} sheet={@sheet} close_path={@close_path} />
        <% else %>
          <p
            id="not-imported"
            class="relative -mt-4 rounded-[1.4rem] bg-white p-5 text-[1.05rem] shadow-[0_1px_0_var(--color-line)]"
          >
            Estamos trayendo las tablas de la liga. La página se actualiza sola cuando lleguen.
          </p>
        <% end %>
      </main>
    </Layouts.app>
    """
  end

  defp table_path(slug, table, competition, team \\ nil) do
    query =
      [categoria: table != "general" && table, torneo: competition, equipo: team]
      |> Enum.filter(fn {_key, value} -> value end)

    ~p"/#{slug}?#{query}"
  end
end
