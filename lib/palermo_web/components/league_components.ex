defmodule PalermoWeb.LeagueComponents do
  @moduledoc """
  Building blocks of the division pages: the division band, the standings
  list, the bottom dock that picks a table, and the team sheet.
  """

  use PalermoWeb, :html

  alias PalermoWeb.Format

  @competitions [apertura: "Apertura", clausura: "Clausura", anual: "Anual"]

  # The browser chrome follows each division's band colour.
  @theme_colors %{"serie-a" => "#0f2a4d", "serie-b" => "#7db3e6"}

  def competitions, do: @competitions

  def competition_name(key), do: Keyword.fetch!(@competitions, key)

  def theme_color(slug), do: Map.get(@theme_colors, slug, "#edf1f4")

  attr :name, :string, required: true
  attr :slug, :string, required: true
  attr :divisions, :list, required: true
  attr :checked_at, :any, default: nil

  def division_band(assigns) do
    ~H"""
    <header
      id="division-hero"
      phx-hook=".ThemeColor"
      data-theme-color={theme_color(@slug)}
      class="overflow-hidden bg-(--field) text-(--on-field)"
    >
      <div class="relative mx-auto max-w-2xl px-4 pt-[max(0.75rem,env(safe-area-inset-top))] pb-9">
        <span
          class="pointer-events-none absolute -right-5 -bottom-[5.75rem] text-[13rem] leading-none font-black text-(--glyph) select-none stretch-wide"
          aria-hidden="true"
        >
          {String.last(@name)}
        </span>

        <div class="relative flex items-center justify-between gap-3">
          <.link
            navigate={~p"/"}
            class="-ml-2 rounded-full px-2 py-2 text-[0.95rem] font-bold transition-opacity hover:opacity-75"
          >
            Liga Palermo
          </.link>
          <.division_switch divisions={@divisions} current={@slug} />
        </div>

        <h1 class="relative mt-7 text-[clamp(2.75rem,14vw,4.5rem)] leading-[0.88] font-black tracking-[-0.02em] stretch-wide">
          {@name}
        </h1>
        <p id="updated-at" class="relative mt-3 text-[0.95rem] font-medium opacity-80">
          <%= if @checked_at do %>
            Actualizado {Format.updated(@checked_at)}
          <% else %>
            Sin actualizar todavía
          <% end %>
        </p>
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".ThemeColor">
        export default {
          mounted() { this.apply() },
          updated() { this.apply() },
          apply() {
            document.querySelector("meta[name=theme-color]")?.setAttribute("content", this.el.dataset.themeColor)
          }
        }
      </script>
    </header>
    """
  end

  attr :divisions, :list, required: true
  attr :current, :string, required: true

  def division_switch(assigns) do
    ~H"""
    <nav
      class="flex rounded-full p-1 ring-1 ring-(--on-field)/25 ring-inset"
      aria-label="Divisiones"
    >
      <.link
        :for={division <- @divisions}
        id={"nav-#{division.slug}"}
        navigate={~p"/#{division.slug}"}
        aria-current={division.slug == @current && "page"}
        aria-label={division.name}
        class={[
          "grid h-8 min-w-12 place-items-center rounded-full px-3 text-[0.95rem] font-extrabold transition-colors stretch-wide",
          if(division.slug == @current,
            do: "bg-(--on-field) text-(--field)",
            else: "hover:bg-(--on-field)/10"
          )
        ]}
      >
        {String.last(division.name)}
      </.link>
    </nav>
    """
  end

  attr :competition, :atom, required: true
  attr :competition_tabs, :list, required: true, doc: "`{key, label, path}` tuples"
  attr :table, :string, required: true
  attr :table_tabs, :list, required: true, doc: "`{key, label, path}` tuples"

  @doc "The floating dock at the bottom of the screen, within thumb reach."
  def dock(assigns) do
    ~H"""
    <div class="fixed inset-x-0 bottom-0 z-30 px-2 pb-[max(0.5rem,env(safe-area-inset-bottom))]">
      <div class="mx-auto grid max-w-2xl gap-1.5 rounded-[1.6rem] bg-navy p-1.5 text-white shadow-[0_18px_40px_-12px_rgb(15_42_77/0.55)]">
        <nav
          id="competition-tabs"
          class="grid grid-cols-3 rounded-full bg-white/8 p-0.5"
          aria-label="Torneo"
        >
          <.link
            :for={{key, label, path} <- @competition_tabs}
            id={"competition-tabs-#{key}"}
            patch={path}
            aria-current={key == @competition && "true"}
            class={[
              "grid h-9 place-items-center rounded-full text-[0.9rem] font-semibold transition-colors",
              if(key == @competition,
                do: "bg-white text-navy",
                else: "text-white/75 hover:text-white"
              )
            ]}
          >
            {label}
          </.link>
        </nav>

        <nav
          id="table-tabs"
          phx-hook=".RevealCurrent"
          class="no-scrollbar relative flex gap-1 overflow-x-auto"
          aria-label="Categorías"
        >
          <.link
            :for={{key, label, path} <- @table_tabs}
            id={"table-tabs-#{key}"}
            patch={path}
            aria-current={key == @table && "true"}
            class={[
              "grid h-11 shrink-0 place-items-center rounded-full px-4 text-[1.05rem] font-bold transition-colors stretch-narrow",
              if(key == @table,
                do: "bg-celeste text-navy",
                else: "text-white/75 hover:bg-white/8 hover:text-white"
              )
            ]}
          >
            {label}
          </.link>
        </nav>
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".RevealCurrent">
        export default {
          mounted() { this.reveal("instant") },
          updated() {
            this.reveal(matchMedia("(prefers-reduced-motion: reduce)").matches ? "instant" : "smooth")
          },
          reveal(behavior) {
            const current = this.el.querySelector("[aria-current]")
            if (!current) return
            const left = current.offsetLeft - (this.el.clientWidth - current.clientWidth) / 2
            this.el.scrollTo({left, behavior})
          }
        }
      </script>
    </div>
    """
  end

  attr :id, :string, required: true
  attr :rows, :any, required: true, doc: "a stream of `%{id:, row:, path:}`"

  @doc "A standings table as a list of rows; each row opens the team sheet."
  def standings(assigns) do
    ~H"""
    <div>
      <div
        class="grid grid-cols-[1.75rem_minmax(0,1fr)_repeat(3,1.75rem)_2.25rem_2.1rem] gap-x-1 border-b border-line px-3 pb-2 text-[0.8rem] font-semibold text-muted"
        aria-hidden="true"
      >
        <span class="text-center">#</span>
        <span>Equipo</span>
        <span class="text-right">PJ</span>
        <span class="text-right">GF</span>
        <span class="text-right">GC</span>
        <span class="text-right">Dif</span>
        <span class="text-right">Pts</span>
      </div>
      <ol id={@id} phx-update="stream" class="divide-y divide-line">
        <li id={"#{@id}-empty"} class="hidden px-3 py-6 text-muted only:block">
          Esta tabla todavía no tiene partidos.
        </li>
        <li :for={{dom_id, entry} <- @rows} id={dom_id}>
          <.link
            patch={entry.path}
            class="grid min-h-13 grid-cols-[1.75rem_minmax(0,1fr)_repeat(3,1.75rem)_2.25rem_2.1rem] items-center gap-x-1 px-3 text-[0.92rem] tabular-nums transition-colors hover:bg-cloud active:bg-celeste/25"
          >
            <span class="grid place-items-center">
              <span class={[
                "grid size-7 place-items-center rounded-full text-[0.95rem] font-bold stretch-narrow",
                if(entry.row.position == 1, do: "bg-sol text-navy", else: "text-muted")
              ]}>
                {entry.row.position}
              </span>
            </span>
            <span class="truncate text-[1.12rem] font-semibold stretch-narrow">{entry.row.team}</span>
            <span class="text-right text-muted">
              <span class="sr-only">jugados</span>{entry.row.played}
            </span>
            <span class="text-right text-muted">
              <span class="sr-only">goles a favor</span>{entry.row.goals_for}
            </span>
            <span class="text-right text-muted">
              <span class="sr-only">goles en contra</span>{entry.row.goals_against}
            </span>
            <span class="text-right text-muted">
              <span class="sr-only">diferencia</span>{Format.signed(entry.row.goal_difference)}
            </span>
            <span class="text-right text-[1.12rem] font-extrabold">
              {entry.row.points}<span class="sr-only"> puntos</span>
            </span>
          </.link>
        </li>
      </ol>
    </div>
    """
  end

  attr :sheet, :map, required: true
  attr :close_path, :string, required: true

  @doc """
  A bottom sheet over the table: a team's results and pending opponents, or a
  club's points per category on the general table. Its URL is the table's
  plus `?equipo=`, so the back button closes it.
  """
  def team_sheet(assigns) do
    ~H"""
    <div
      id="team-sheet"
      class="fixed inset-0 z-40"
      role="dialog"
      aria-modal="true"
      aria-labelledby="team-sheet-title"
      phx-mounted={JS.add_class("overflow-hidden", to: "body") |> JS.focus(to: "#team-sheet-panel")}
      phx-remove={
        JS.remove_class("overflow-hidden", to: "body")
        |> JS.transition({"transition duration-150 ease-in", "opacity-100", "opacity-0"},
          to: "#team-sheet-backdrop",
          time: 150
        )
        |> JS.transition(
          {"transition duration-150 ease-in", "translate-y-0", "translate-y-full"},
          to: "#team-sheet-panel",
          time: 150
        )
      }
      phx-window-keydown={JS.patch(@close_path)}
      phx-key="Escape"
    >
      <.link
        id="team-sheet-backdrop"
        patch={@close_path}
        class="sheet-backdrop absolute inset-0 bg-navy/45"
        aria-hidden="true"
        tabindex="-1"
      ></.link>

      <div
        id="team-sheet-panel"
        phx-hook=".DragToClose"
        tabindex="-1"
        class="sheet-panel outline-none absolute inset-x-0 bottom-0 mx-auto max-h-[88svh] max-w-2xl overflow-y-auto overscroll-contain rounded-t-[1.75rem] bg-white pb-[max(1.25rem,env(safe-area-inset-bottom))]"
      >
        <div data-drag class="sticky top-0 z-10 bg-white px-4 pt-2.5 pb-3">
          <span class="mx-auto block h-1.5 w-10 rounded-full bg-line" aria-hidden="true"></span>
          <div class="mt-3 flex items-start gap-3">
            <span class={[
              "grid size-11 shrink-0 place-items-center rounded-full text-xl font-extrabold stretch-narrow",
              if(@sheet.row.position == 1, do: "bg-sol", else: "bg-cloud")
            ]}>
              {@sheet.row.position}<span class="sr-only">º</span>
            </span>
            <div class="min-w-0 flex-1">
              <h2 id="team-sheet-title" class="text-[1.7rem] leading-tight font-bold stretch-narrow">
                {@sheet.row.team}
              </h2>
              <p class="text-[0.92rem] text-muted">{@sheet.context}</p>
            </div>
            <.link
              id="team-sheet-close"
              data-close
              patch={@close_path}
              class="-mr-1 grid size-10 shrink-0 place-items-center rounded-full bg-cloud transition-colors hover:bg-line"
              aria-label="Cerrar"
            >
              <.icon name="hero-x-mark-mini" class="size-5" />
            </.link>
          </div>
        </div>

        <div class="grid gap-7 px-4 pt-1">
          <.stat_grid row={@sheet.row} />

          <section :if={@sheet.kind == :club} id="club-categories">
            <h3 class="mb-1 text-[1.05rem] font-bold">Puntos por categoría</h3>
            <ol class="divide-y divide-line">
              <li :for={category <- @sheet.categories}>
                <.link
                  :if={category.row}
                  id={"club-category-#{category.name}"}
                  patch={category.path}
                  class="-mx-2 grid min-h-12 grid-cols-[4rem_minmax(0,1fr)_auto] items-center gap-3 rounded-lg px-2 tabular-nums transition-colors hover:bg-cloud"
                >
                  <span class="text-[1.12rem] font-bold stretch-narrow">{category.name}</span>
                  <span class="text-muted">{category.row.position}º en la tabla</span>
                  <span class="text-[1.12rem] font-extrabold">{category.row.points} pts</span>
                </.link>
                <p
                  :if={!category.row}
                  class="grid min-h-12 grid-cols-[4rem_minmax(0,1fr)] items-center gap-3 text-muted"
                >
                  <span class="text-[1.12rem] font-bold stretch-narrow">{category.name}</span>
                  <span>No juega esta categoría</span>
                </p>
              </li>
            </ol>
          </section>

          <section :if={@sheet.kind == :team} id="team-played">
            <h3 class="mb-1 text-[1.05rem] font-bold">Partidos</h3>
            <ol :if={@sheet.entry.played != []} class="divide-y divide-line">
              <li :for={match <- @sheet.entry.played}><.played_match match={match} /></li>
            </ol>
            <p :if={@sheet.entry.played == []} class="py-2 text-muted">
              Todavía no jugó en este torneo.
            </p>
          </section>

          <section :if={@sheet.kind == :team} id="team-pending">
            <h3 class="text-[1.05rem] font-bold">Le falta jugar con</h3>
            <ul :if={@sheet.entry.pending != []} class="mt-2.5 flex flex-wrap gap-1.5">
              <li
                :for={opponent <- @sheet.entry.pending}
                class="rounded-full border border-line px-3 py-1 text-[1.02rem] font-semibold stretch-narrow"
              >
                {opponent}
              </li>
            </ul>
            <p :if={@sheet.entry.pending == []} class="mt-1 text-muted">
              Ya jugó con todos los equipos de la categoría.
            </p>
          </section>
        </div>
      </div>

      <script :type={Phoenix.LiveView.ColocatedHook} name=".DragToClose">
        // Pull the sheet down by its header to close it.
        export default {
          mounted() {
            const handle = this.el.querySelector("[data-drag]")
            let startY = null
            let offset = 0

            handle.addEventListener("touchstart", event => {
              if (this.el.scrollTop > 0) return
              startY = event.touches[0].clientY
              offset = 0
              this.el.style.transition = "none"
            }, {passive: true})

            handle.addEventListener("touchmove", event => {
              if (startY === null) return
              offset = Math.max(0, event.touches[0].clientY - startY)
              this.el.style.transform = `translateY(${offset}px)`
            }, {passive: true})

            handle.addEventListener("touchend", () => {
              if (startY === null) return
              startY = null
              this.el.style.transition = "transform 160ms ease-out"
              if (offset > 90) {
                this.el.style.transform = "translateY(100%)"
                this.el.querySelector("[data-close]").click()
              } else {
                this.el.style.transform = ""
              }
            })
          }
        }
      </script>
    </div>
    """
  end

  attr :row, :map, required: true

  defp stat_grid(assigns) do
    ~H"""
    <dl class="grid grid-cols-4 gap-px overflow-hidden rounded-2xl bg-line ring-1 ring-line">
      <div
        :for={{label, value, strong?} <- stats(@row)}
        class={["grid gap-1 px-2.5 py-2.5", if(strong?, do: "bg-navy text-white", else: "bg-white")]}
      >
        <dt class={["text-[0.78rem]", if(strong?, do: "text-white/70", else: "text-muted")]}>
          {label}
        </dt>
        <dd class="text-[1.6rem] leading-none font-extrabold tabular-nums stretch-narrow">
          {value}
        </dd>
      </div>
    </dl>
    """
  end

  defp stats(row) do
    [
      {"Puntos", row.points, true},
      {"Jugados", row.played, false},
      {"Ganados", row.won, false},
      {"Empates", row.drawn, false},
      {"Perdidos", row.lost, false},
      {"A favor", row.goals_for, false},
      {"En contra", row.goals_against, false},
      {"Diferencia", Format.signed(row.goal_difference), false}
    ]
  end

  attr :match, :map, required: true

  defp played_match(%{match: %{details: nil}} = assigns) do
    ~H"""
    <div class="grid min-h-14 grid-cols-[1.75rem_minmax(0,1fr)_auto] items-center gap-3 py-2">
      <.result_mark result={@match.result} />
      <.match_label match={@match} />
      <span class="text-[1.3rem] font-extrabold tabular-nums stretch-narrow">{@match.score}</span>
    </div>
    """
  end

  defp played_match(assigns) do
    ~H"""
    <details id={@match.id} phx-mounted={JS.ignore_attributes(["open"])} class="group">
      <summary class="grid min-h-14 cursor-pointer grid-cols-[1.75rem_minmax(0,1fr)_auto_1.25rem] items-center gap-3 py-2">
        <.result_mark result={@match.result} />
        <.match_label match={@match} />
        <span class="text-[1.3rem] font-extrabold tabular-nums stretch-narrow">{@match.score}</span>
        <.icon
          name="hero-chevron-down-mini"
          class="size-5 text-muted transition-transform group-open:rotate-180"
        />
      </summary>

      <div class="mb-3 grid gap-3 rounded-2xl bg-cloud p-3.5">
        <p :if={@match.when_where != ""} class="text-[0.92rem] text-muted">{@match.when_where}</p>
        <p :if={@match.sheet_score} class="text-[0.92rem]">
          La planilla de {@match.details.source_team} lo tiene {@match.sheet_score}.
        </p>

        <section>
          <h4 class="mb-1.5 font-semibold">Goles de {@match.details.source_team}</h4>
          <ul :if={@match.details.goals != []} class="grid gap-1">
            <li :for={goal <- @match.details.goals} class="flex items-baseline justify-between gap-3">
              <span>{goal.player}</span>
              <span class="font-bold tabular-nums">
                {goal.goals} {if goal.goals == 1, do: "gol", else: "goles"}
              </span>
            </li>
          </ul>
          <p :if={@match.details.goals == []} class="text-muted">Sin goleadores cargados.</p>
        </section>

        <p :if={@match.details.note} class="border-l-3 border-sol pl-2.5">{@match.details.note}</p>
      </div>
    </details>
    """
  end

  attr :match, :map, required: true

  defp match_label(assigns) do
    ~H"""
    <span class="min-w-0">
      <span class="block truncate text-[1.08rem] font-semibold stretch-narrow">
        {@match.opponent}
      </span>
      <span class="block text-[0.85rem] text-muted">
        {@match.round}, {if @match.home?, do: "de local", else: "de visitante"}
      </span>
    </span>
    """
  end

  attr :result, :atom, required: true

  defp result_mark(assigns) do
    ~H"""
    <span
      class={[
        "grid size-7 place-items-center rounded-lg text-[0.85rem] font-extrabold text-white",
        case @result do
          :won -> "bg-win"
          :drawn -> "bg-draw"
          :lost -> "bg-loss"
        end
      ]}
      title={result_name(@result)}
    >
      <span aria-hidden="true">{result_letter(@result)}</span>
      <span class="sr-only">{result_name(@result)}</span>
    </span>
    """
  end

  defp result_letter(:won), do: "G"
  defp result_letter(:drawn), do: "E"
  defp result_letter(:lost), do: "P"

  defp result_name(:won), do: "Ganó"
  defp result_name(:drawn), do: "Empató"
  defp result_name(:lost), do: "Perdió"

  @doc """
  One entry per team of a category table: its official row, the results it
  played seen from its side, and the opponents it can still meet.
  """
  def team_entries(%{standings: standings, results: results, next_games: next_games}) do
    Enum.map(standings, fn row ->
      %{
        id: "team-" <> team_slug(row.team),
        slug: team_slug(row.team),
        row: row,
        played:
          results
          |> Enum.filter(&(row.team in [&1.home, &1.away]))
          |> Enum.map(&played(&1, row.team)),
        pending:
          next_games
          |> Enum.filter(&(row.team in [&1.home, &1.away]))
          |> Enum.map(&opponent(&1, row.team))
      }
    end)
  end

  def general_entries(rows) do
    Enum.map(rows, &%{id: "general-" <> team_slug(&1.team), slug: team_slug(&1.team), row: &1})
  end

  def team_slug(name),
    do: name |> String.downcase() |> String.replace(~r/[^a-z0-9]+/, "-") |> String.trim("-")

  defp played(match, team) do
    details = Map.get(match, :details)
    home? = match.home == team

    {own, other} =
      if home?,
        do: {match.home_goals, match.away_goals},
        else: {match.away_goals, match.home_goals}

    %{
      id: "match-#{team_slug(team)}-#{match.position}",
      round: match.round,
      home?: home?,
      opponent: opponent(match, team),
      score: "#{own}–#{other}",
      result: result(own, other),
      details: details,
      when_where: details && when_where(details),
      sheet_score: details && sheet_score(match, details.source_score)
    }
  end

  defp result(own, other) when is_integer(own) and is_integer(other) do
    cond do
      own > other -> :won
      own == other -> :drawn
      true -> :lost
    end
  end

  defp when_where(details) do
    case {details.date && Format.date(details.date), details.venue} do
      {nil, ""} -> ""
      {date, ""} -> date
      {nil, venue} -> "Cancha #{venue}"
      {date, venue} -> "#{date}, cancha #{venue}"
    end
  end

  # The team's own sheet as "HOME 3–1 AWAY" when it disagrees with the league.
  defp sheet_score(match, source) do
    {home, away} =
      cond do
        source.home == match.home and source.away == match.away ->
          {source.home_goals, source.away_goals}

        source.home == match.away and source.away == match.home ->
          {source.away_goals, source.home_goals}

        true ->
          {match.home_goals, match.away_goals}
      end

    if {home, away} != {match.home_goals, match.away_goals},
      do: "#{match.home} #{home}–#{away} #{match.away}"
  end

  defp opponent(match, team), do: if(match.home == team, do: match.away, else: match.home)
end
