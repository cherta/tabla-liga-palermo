defmodule PalermoWeb.LeagueComponents do
  @moduledoc "Building blocks of the division pages: navigation, tabs and tables."

  use PalermoWeb, :html

  @competitions [apertura: "Apertura", clausura: "Clausura", anual: "Anual"]

  def competitions, do: @competitions

  attr :divisions, :list, required: true
  attr :current, :string, required: true

  def division_nav(assigns) do
    ~H"""
    <nav class="mt-0.5 mb-3 flex items-center justify-between gap-3" aria-label="Divisiones">
      <.link navigate={~p"/"} class={nav_link_class(false)}>Todas las series</.link>
      <div class="flex gap-1.5">
        <.link
          :for={division <- @divisions}
          id={"nav-#{division.slug}"}
          navigate={~p"/#{division.slug}"}
          aria-current={division.slug == @current && "page"}
          class={nav_link_class(division.slug == @current)}
        >
          {division.name}
        </.link>
      </div>
    </nav>
    """
  end

  defp nav_link_class(current?) do
    [
      "border px-2.5 py-1.5 text-xs font-black transition duration-150",
      if(current?,
        do: "border-(--brand) bg-(--brand) text-white",
        else: "border-(--line) bg-(--surface) text-(--brand-dark) hover:border-(--brand)"
      )
    ]
  end

  attr :id, :string, required: true
  attr :label, :string, required: true
  attr :tabs, :list, required: true, doc: "`{key, label, path}` tuples"
  attr :current, :any, required: true

  def tab_bar(assigns) do
    ~H"""
    <nav id={@id} class="no-scrollbar flex gap-2 overflow-x-auto pb-1" aria-label={@label}>
      <.link
        :for={{key, label, path} <- @tabs}
        id={"#{@id}-#{key}"}
        patch={path}
        aria-current={key == @current && "true"}
        class={[
          "shrink-0 border px-3 py-2 text-[0.82rem] font-black tracking-[0.01em] transition duration-150",
          if(key == @current,
            do: "border-(--brand) bg-(--brand) text-white",
            else: "border-(--line) bg-(--surface) text-(--brand-dark) hover:border-(--brand)"
          )
        ]}
      >
        {label}
      </.link>
    </nav>
    """
  end

  attr :rows, :any, required: true, doc: "a stream of `%{id:, row:}`"

  def general_table(assigns) do
    ~H"""
    <div class="overflow-x-auto border border-(--line)">
      <table class="w-full min-w-[22rem] border-collapse bg-(--surface) text-[0.84rem]">
        <thead>
          <tr class="bg-(--surface-2) text-[0.68rem] tracking-[0.08em] text-(--muted) uppercase">
            <th class="w-12 border-b border-(--line) px-2 py-2.5 text-right">Pos</th>
            <th class="border-b border-(--line) px-2 py-2.5 text-left">Equipo</th>
            <th class="w-14 border-b border-(--line) px-2 py-2.5 text-right">Pts</th>
            <th class="w-14 border-b border-(--line) px-2 py-2.5 text-right">PJ</th>
            <th class="w-14 border-b border-(--line) px-2 py-2.5 text-right">Dif</th>
          </tr>
        </thead>
        <tbody id="general-rows" phx-update="stream">
          <tr id="general-empty" class="hidden only:table-row">
            <td colspan="5" class="px-2 py-3 text-(--muted)">No hay tabla disponible.</td>
          </tr>
          <tr
            :for={{dom_id, %{row: row}} <- @rows}
            id={dom_id}
            class="border-b border-(--line) last:border-0"
          >
            <td class="px-2 py-2.5 text-right font-black text-(--muted)">{row.position}</td>
            <td class="px-2 py-2.5 font-black whitespace-nowrap text-(--brand-dark)">{row.team}</td>
            <td class="px-2 py-2.5 text-right font-extrabold">{row.points}</td>
            <td class="px-2 py-2.5 text-right font-extrabold">{row.played}</td>
            <td class="px-2 py-2.5 text-right font-extrabold">{row.goal_difference}</td>
          </tr>
        </tbody>
      </table>
    </div>
    """
  end

  attr :rows, :any, required: true, doc: "a stream of team entries from `team_entries/1`"

  def category_table(assigns) do
    ~H"""
    <div class="grid overflow-hidden border border-(--line) bg-(--surface)">
      <div
        class="grid grid-cols-[2.2rem_minmax(0,1fr)_2.7rem_2.7rem_2.7rem] items-center gap-x-1.5 border-b border-(--line) bg-(--surface-2) px-2 py-2.5 text-[0.68rem] font-black tracking-[0.08em] text-(--muted) uppercase"
        aria-hidden="true"
      >
        <span class="text-right">Pos</span>
        <span>Equipo</span>
        <span class="text-right">Pts</span>
        <span class="text-right">PJ</span>
        <span class="text-right">Dif</span>
      </div>
      <div id="team-rows" phx-update="stream">
        <p id="team-rows-empty" class="hidden px-2 py-3 text-[0.86rem] text-(--muted) only:block">
          No hay tabla disponible.
        </p>
        <details
          :for={{dom_id, entry} <- @rows}
          id={dom_id}
          phx-mounted={JS.ignore_attributes(["open"])}
          class="group border-b border-(--line) last:border-0 open:bg-(--expanded)"
        >
          <summary class="grid cursor-pointer grid-cols-[2.2rem_minmax(0,1fr)_2.7rem_2.7rem_2.7rem] items-center gap-x-1.5 px-2 py-2.5 transition duration-150 hover:bg-(--surface-2)">
            <span class="text-right text-[0.82rem] font-black text-(--muted)">{entry.row.position}</span>
            <span class="flex min-w-0 items-center gap-1.5 text-[0.84rem] font-black text-(--brand-dark)">
              <span class="truncate">{entry.row.team}</span>
              <.icon
                name="hero-chevron-down-mini"
                class="size-4 shrink-0 text-(--muted) transition duration-150 group-open:rotate-180"
              />
            </span>
            <span class="text-right text-[0.84rem] font-extrabold">{entry.row.points}</span>
            <span class="text-right text-[0.84rem] font-extrabold">{entry.row.played}</span>
            <span class="text-right text-[0.84rem] font-extrabold">{entry.row.goal_difference}</span>
          </summary>

          <div class="grid gap-3.5 border-t border-(--line) px-2 pb-3">
            <div
              class="no-scrollbar flex gap-1.5 overflow-x-auto pt-2.5"
              aria-label={"Estadísticas de #{entry.row.team}"}
            >
              <span
                :for={{label, value} <- stat_chips(entry.row)}
                class="shrink-0 bg-(--green-soft) px-2 py-1 text-[0.68rem] font-black text-(--green-ink)"
              >
                {label} {value}
              </span>
            </div>

            <section>
              <h4 class="mb-1.5 text-[0.78rem] font-black tracking-[0.06em] text-(--brand-dark) uppercase">
                Jugados
              </h4>
              <div :if={entry.played != []} class="grid gap-1">
                <.played_match :for={match <- entry.played} match={match} />
              </div>
              <p :if={entry.played == []} class="text-[0.78rem] text-(--muted)">
                Sin partidos jugados.
              </p>
            </section>

            <section>
              <h4 class="mb-1.5 text-[0.78rem] font-black tracking-[0.06em] text-(--brand-dark) uppercase">
                Próximos cruces posibles
              </h4>
              <div :if={entry.pending != []} class="grid gap-1">
                <article
                  :for={opponent <- entry.pending}
                  class="grid grid-cols-[2rem_1fr] items-center gap-2 border-l-3 border-(--green) bg-(--surface-2) p-2 text-[0.78rem]"
                >
                  <span class="text-[0.68rem] font-extrabold text-(--muted)">vs</span>
                  <strong>{opponent}</strong>
                </article>
              </div>
              <p :if={entry.pending == []} class="text-[0.78rem] text-(--muted)">
                Sin cruces pendientes inferidos.
              </p>
            </section>
          </div>
        </details>
      </div>
    </div>
    """
  end

  attr :match, :map, required: true

  defp played_match(%{match: %{details: nil}} = assigns) do
    ~H"""
    <article class="grid grid-cols-[4.3rem_1fr_auto] items-center gap-2 border-l-3 border-(--brand) bg-(--surface-2) p-2 text-[0.78rem]">
      <span class="text-[0.68rem] font-extrabold text-(--muted)">{@match.round}</span>
      <strong>{@match.opponent}</strong>
      <b class="text-(--brand-dark)">{@match.score}</b>
    </article>
    """
  end

  defp played_match(assigns) do
    ~H"""
    <details
      id={@match.id}
      phx-mounted={JS.ignore_attributes(["open"])}
      class="group/match border-l-3 border-(--brand) bg-(--surface-2) text-[0.78rem]"
    >
      <summary class="grid cursor-pointer grid-cols-[4.3rem_1fr_auto_auto] items-center gap-2 p-2">
        <span class="text-[0.68rem] font-extrabold text-(--muted)">{@match.round}</span>
        <strong>{@match.opponent}</strong>
        <b class="text-(--brand-dark)">{@match.score}</b>
        <span
          class="grid size-6 place-items-center rounded-full border border-(--line) text-(--muted) transition group-open/match:border-(--brand) group-open/match:text-(--brand)"
          aria-label={"Ver detalle de #{@match.home} contra #{@match.away}"}
        >
          <.icon name="hero-information-circle-mini" class="size-4" />
        </span>
      </summary>

      <div class="grid gap-3 border-t border-(--line) bg-(--surface) p-3">
        <p class="flex flex-wrap items-baseline gap-x-2 gap-y-0.5 text-base font-black tracking-[-0.03em]">
          <span>{@match.home}</span>
          <b class="text-(--brand-dark)">{@match.detail_score}</b>
          <span>{@match.away}</span>
        </p>

        <div :if={@match.details.date || @match.details.venue != ""} class="flex flex-wrap gap-1.5">
          <span :if={@match.details.date} class="bg-(--surface-2) px-2 py-1 font-extrabold">
            {PalermoWeb.Format.date(@match.details.date)}
          </span>
          <span :if={@match.details.venue != ""} class="bg-(--surface-2) px-2 py-1 font-extrabold">
            Cancha: {@match.details.venue}
          </span>
        </div>

        <section>
          <h4 class="mb-1.5 text-[0.78rem] font-black tracking-[0.06em] text-(--brand-dark) uppercase">
            Goles de {@match.details.source_team}
          </h4>
          <ul :if={@match.details.goals != []} class="grid gap-1">
            <li
              :for={goal <- @match.details.goals}
              class="flex justify-between gap-3 bg-(--surface-2) px-2 py-1 font-extrabold"
            >
              <strong>{goal.player}</strong>
              <span aria-label={"#{goal.goals} #{if goal.goals == 1, do: "gol", else: "goles"}"}>
                {String.duplicate("⚽", goal.goals)}
              </span>
            </li>
          </ul>
          <p :if={@match.details.goals == []} class="text-[0.78rem] text-(--muted)">
            Sin detalle de goleadores.
          </p>
        </section>

        <p
          :if={@match.details.note}
          class="border-l-3 border-(--green) bg-(--surface-2) px-2 py-1 font-extrabold text-(--brand-dark)"
        >
          {@match.details.note}
        </p>
      </div>
    </details>
    """
  end

  defp stat_chips(row) do
    [PG: row.won, PE: row.drawn, PP: row.lost, GF: row.goals_for, GC: row.goals_against]
  end

  @doc """
  One entry per team of a category table: its official row, the results it
  played seen from its side, and the opponents it can still meet.
  """
  def team_entries(%{standings: standings, results: results, next_games: next_games}) do
    Enum.map(standings, fn row ->
      %{
        id: "team-" <> slug(row.team),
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

  def general_entries(rows), do: Enum.map(rows, &%{id: "general-" <> slug(&1.team), row: &1})

  defp played(match, team) do
    details = Map.get(match, :details)

    %{
      id: "match-#{slug(team)}-#{match.position}",
      round: match.round,
      home: match.home,
      away: match.away,
      opponent: opponent(match, team),
      score:
        if(match.home == team,
          do: "#{match.home_goals} - #{match.away_goals}",
          else: "#{match.away_goals} - #{match.home_goals}"
        ),
      details: details,
      detail_score: details && detail_score(match, details.source_score)
    }
  end

  # The league's score, with the team sheet's in parentheses when they disagree.
  defp detail_score(match, source) do
    {home, away} =
      cond do
        source.home == match.home and source.away == match.away ->
          {source.home_goals, source.away_goals}

        source.home == match.away and source.away == match.home ->
          {source.away_goals, source.home_goals}

        true ->
          {match.home_goals, match.away_goals}
      end

    if {home, away} == {match.home_goals, match.away_goals},
      do: "#{match.home_goals} - #{match.away_goals}",
      else: "#{match.home_goals} (#{home}) - #{match.away_goals} (#{away})"
  end

  defp opponent(match, team), do: if(match.home == team, do: match.away, else: match.home)

  defp slug(name),
    do: name |> String.downcase() |> String.replace(~r/[^a-z0-9]+/, "-") |> String.trim("-")
end
