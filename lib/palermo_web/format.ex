defmodule PalermoWeb.Format do
  @moduledoc "Spanish (Uruguay) date formatting without a time zone database."

  @months ~w(ene feb mar abr may jun jul ago sep oct nov dic)

  # Uruguay has stayed on UTC−03:00 all year since dropping daylight saving in 2015.
  @montevideo_offset -3 * 3600

  @doc "`12 oct 2026` for an ISO date; other text unchanged."
  def date(nil), do: nil

  def date(iso) when is_binary(iso) do
    case Date.from_iso8601(iso) do
      {:ok, date} -> "#{date.day} #{Enum.at(@months, date.month - 1)} #{date.year}"
      {:error, _} -> iso
    end
  end

  @doc "`29 oct 2026, 08:00` in Montevideo time."
  def datetime(%DateTime{} = utc) do
    local = DateTime.add(utc, @montevideo_offset)
    minutes = local.minute |> Integer.to_string() |> String.pad_leading(2, "0")
    hours = local.hour |> Integer.to_string() |> String.pad_leading(2, "0")
    "#{date(Date.to_iso8601(DateTime.to_date(local)))}, #{hours}:#{minutes}"
  end
end
