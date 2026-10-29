defmodule Palermo.Ingest.ScrapeWorker do
  @moduledoc "Imports one division's sheets. Scheduled hourly; see the Oban crontab."

  use Oban.Worker,
    queue: :scrape,
    max_attempts: 3,
    unique: [period: 600, keys: [:division], states: :incomplete]

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"division" => slug}}) do
    with {:ok, _outcome} <- slug |> Palermo.Ingest.Sources.fetch!() |> Palermo.Ingest.run(),
         do: :ok
  end
end
