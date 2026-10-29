defmodule PalermoWeb.DivisionLive do
  @moduledoc """
  A division's tables. `?categoria=` picks the general table (default) or a
  category, `?torneo=` the competition (default: the current one). Refreshes
  when an import lands.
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
       divisions: divisions,
       page_title: "#{config.name} #{config.season}",
       page_description:
         "Tabla de posiciones, resultados y partidos pendientes de #{config.name} #{config.season} Liga Palermo.",
       canonical_path: "/#{slug}",
       heading: "#{config.name} #{config.season}"
     )
     |> stream_configure(:rows, dom_id: & &1.id)}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    {:noreply, socket |> assign(params: params) |> load()}
  end

  @impl true
  def handle_info({:board_updated, _slug}, socket), do: {:noreply, load(socket)}

  defp load(socket) do
    summary = Board.summary(socket.assigns.slug)
    params = socket.assigns.params
    categories = if summary, do: summary.categories, else: []
    table = if params["categoria"] in categories, do: params["categoria"], else: "general"
    default = if summary, do: summary.default_competition, else: :clausura

    competition =
      Enum.find(Keyword.keys(competitions()), default, &(Atom.to_string(&1) == params["torneo"]))

    entries =
      cond do
        is_nil(summary) -> []
        table == "general" -> general_entries(Board.general(socket.assigns.slug, competition))
        true -> team_entries(Board.category(socket.assigns.slug, table, competition))
      end

    socket
    |> assign(summary: summary, table: table, competition: competition, categories: categories)
    |> stream(:rows, entries, reset: true)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} theme={@slug}>
      <main class="mx-auto w-full max-w-[50rem] p-3.5">
        <.division_nav divisions={@divisions} current={@slug} />

        <header
          id="division-hero"
          class="hero-panel my-1 mb-3.5 grid gap-4 border border-(--hero-border) p-4 text-white shadow-(--shadow)"
        >
          <div>
            <p class="text-xs font-black tracking-[0.13em] text-(--mint) uppercase">Liga Palermo</p>
            <h1 class="mt-1 text-[clamp(2.15rem,11vw,4rem)] leading-[0.95] font-black tracking-[-0.06em]">
              {@heading}
            </h1>
            <p class="mt-2.5 max-w-[27rem] text-[0.98rem] leading-snug text-(--hero-copy)">
              Tablas del Apertura, Clausura y acumulado anual, con resultados por equipo.
            </p>
          </div>
          <p
            id="updated-at"
            class="w-fit border border-white/25 bg-white/10 px-2 py-1.5 text-xs font-bold text-[#edf7ff]"
          >
            <%= if @summary && @summary.checked_at do %>
              Actualizado: {PalermoWeb.Format.datetime(@summary.checked_at)}
            <% else %>
              Sin actualizar
            <% end %>
          </p>
        </header>

        <%= if @summary do %>
          <section aria-label="Tablas por categoría">
            <div class="mt-3.5 mb-3">
              <.tab_bar
                id="table-tabs"
                label="Categorías"
                current={@table}
                tabs={
                  [{"general", "General", table_path(@slug, "general", @competition)}] ++
                    Enum.map(@categories, &{&1, &1, table_path(@slug, &1, @competition)})
                }
              />
            </div>

            <section
              id="table-panel"
              class="border border-(--line) bg-white/90 p-3.5 shadow-(--shadow)"
            >
              <div class="mb-3 flex flex-wrap items-start justify-between gap-4">
                <div>
                  <p class="text-xs font-black tracking-[0.13em] text-(--green) uppercase">
                    {if @table == "general", do: "Todas las categorías", else: "Categoría"}
                  </p>
                  <h2 id="table-title" class="mt-0.5 text-2xl font-black tracking-[-0.04em]">
                    {if @table == "general", do: "Tabla general", else: @table}
                  </h2>
                </div>
                <.tab_bar
                  id="competition-tabs"
                  label="Torneo"
                  current={@competition}
                  tabs={
                    Enum.map(competitions(), fn {key, label} ->
                      {key, label, table_path(@slug, @table, key)}
                    end)
                  }
                />
              </div>

              <.general_table :if={@table == "general"} rows={@streams.rows} />
              <.category_table :if={@table != "general"} rows={@streams.rows} />
            </section>
          </section>

          <footer class="flex flex-wrap gap-3 pt-4 pb-1.5 text-[0.82rem] font-black text-(--brand)">
            <a href={@summary.sources.page} class="underline-offset-2 hover:underline">Fuente Liga Palermo</a>
            <a href={@summary.sources.results_pdf} class="underline-offset-2 hover:underline">PDF resultados</a>
            <a href={@summary.sources.apertura_pdf} class="underline-offset-2 hover:underline">PDF Apertura</a>
            <a href={@summary.sources.season_pdf} class="underline-offset-2 hover:underline">PDF Clausura y Anual</a>
          </footer>
        <% else %>
          <p id="not-imported" class="border border-(--line) bg-(--surface) p-4 text-(--muted)">
            Estamos trayendo las tablas de la liga. Esta página se actualiza sola cuando lleguen.
          </p>
        <% end %>
      </main>
    </Layouts.app>
    """
  end

  defp table_path(slug, "general", competition), do: ~p"/#{slug}?#{%{torneo: competition}}"

  defp table_path(slug, category, competition),
    do: ~p"/#{slug}?#{%{categoria: category, torneo: competition}}"
end
