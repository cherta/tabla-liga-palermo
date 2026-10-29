defmodule Palermo.League.Board do
  @moduledoc """
  What the pages show, cached per division in ETS as small slices: the division
  summary, each general table, and each category's table for one competition.
  A page holds only the slice it renders.

  The owner process loads a division once on first read, and reloads it when
  `Palermo.Ingest` broadcasts an import; it then broadcasts
  `{:board_updated, slug}` on `topic(slug)` so open pages refresh. With
  `config :palermo, Palermo.League.Board, cache: false` (tests) every read goes
  to the database in the caller.
  """

  use GenServer

  require Ash.Query

  alias Palermo.Ingest.{Document, Sources}
  alias Palermo.League.Official

  @table __MODULE__

  def topic(slug), do: "board:" <> slug

  def start_link(_opts), do: GenServer.start_link(__MODULE__, nil, name: __MODULE__)

  @doc """
  The division's name, season, categories, default competition, update
  times and club kits (`%{name => kit | nil}`, see `Palermo.League.Kits.kit/1`). `nil` before the first import; raises for unknown slugs.
  """
  def summary(slug), do: read(slug, :summary)

  def general(slug, competition), do: read(slug, {:general, competition}) || []

  @doc "`%{standings: rows, results: matches, next_games: pairings}`, or nil for an unknown category."
  def category(slug, name, competition), do: read(slug, {:category, name, competition})

  defp read(slug, key) do
    config = Sources.fetch!(slug)

    if cache?() do
      with [] <- :ets.lookup(@table, {slug, key}),
           [] <- :ets.lookup(@table, {slug, :loaded}) do
        :ok = GenServer.call(__MODULE__, {:load, config}, 30_000)
        lookup(slug, key)
      else
        [{{^slug, :loaded}, true}] -> nil
        [{_key, value}] -> value
      end
    else
      config |> slices() |> Map.get(key)
    end
  end

  defp lookup(slug, key) do
    case :ets.lookup(@table, {slug, key}) do
      [{_key, value}] -> value
      [] -> nil
    end
  end

  defp cache?, do: Application.get_env(:palermo, __MODULE__, [])[:cache] != false

  @impl GenServer
  def init(nil) do
    :ets.new(@table, [:named_table, :set, :protected, read_concurrency: true])

    for config <- Sources.divisions(),
        do: Phoenix.PubSub.subscribe(Palermo.PubSub, Palermo.Ingest.topic(config.slug))

    {:ok, nil}
  end

  @impl GenServer
  def handle_call({:load, config}, _from, state) do
    if :ets.lookup(@table, {config.slug, :loaded}) == [], do: store(config)
    {:reply, :ok, state}
  end

  @impl GenServer
  def handle_info({:official_updated, slug}, state) do
    if cache?(), do: store(Sources.fetch!(slug))
    Phoenix.PubSub.broadcast(Palermo.PubSub, topic(slug), {:board_updated, slug})
    {:noreply, state}
  end

  defp store(config) do
    slices = slices(config)
    :ets.match_delete(@table, {{config.slug, :_}, :_})

    :ets.insert(@table, [
      {{config.slug, :loaded}, true}
      | Enum.map(slices, fn {key, value} -> {{config.slug, key}, value} end)
    ])
  end

  defp slices(config) do
    case Palermo.League.get_division(config.slug) do
      {:ok, division} -> division_slices(config, division)
      {:error, _not_found} -> %{summary: nil}
    end
  end

  defp division_slices(config, division) do
    document = Official.document(division)

    summary = %{
      slug: config.slug,
      name: division.name,
      season: division.season,
      checked_at: division.checked_at,
      changed_at: division.changed_at,
      categories: Enum.map(document.categories, & &1.name),
      default_competition: current_competition(document),
      kits: kits(division)
    }

    general =
      for competition <- Document.competitions(),
          do: {{:general, competition}, document.general_tables[competition]}

    categories =
      for category <- document.categories,
          {competition, table} <- category.competitions,
          do: {{:category, category.name, competition}, table}

    Map.new([{:summary, summary} | general ++ categories])
  end

  defp kits(division) do
    Palermo.League.Club
    |> Ash.Query.filter(division_id == ^division.id)
    |> Ash.read!()
    |> Map.new(&{&1.name, Palermo.League.Kits.kit(&1)})
  end

  # The Clausura once it has started, otherwise the Apertura.
  defp current_competition(document) do
    if Enum.any?(document.categories, &(&1.competitions.clausura.results != [])),
      do: :clausura,
      else: :apertura
  end
end
