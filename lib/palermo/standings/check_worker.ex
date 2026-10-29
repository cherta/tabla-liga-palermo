defmodule Palermo.Standings.CheckWorker do
  @moduledoc "Records the standings check for a division after each changed import."

  use Oban.Worker, queue: :default, max_attempts: 3, unique: [period: 60, keys: [:division]]

  require Logger

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"division" => slug}}) do
    division = Palermo.League.get_division!(slug)

    differences =
      division |> Palermo.League.Official.document() |> Palermo.Standings.Check.differences()

    if differences != [] do
      Logger.info(
        "#{slug}: official tables differ from computed ones in #{length(differences)} places"
      )
    end

    check = %{checked_at: DateTime.utc_now(), differences: differences}
    Ash.update!(division, %{standings_check: check}, action: :record_standings_check)
    :ok
  end
end
