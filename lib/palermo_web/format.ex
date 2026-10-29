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
    "#{date(Date.to_iso8601(DateTime.to_date(local)))}, #{clock(local)}"
  end

  @doc "`hoy a las 14:05`, `ayer a las 21:00` or `el 5 abr a las 21:00`, in Montevideo time."
  def updated(%DateTime{} = utc, now \\ DateTime.utc_now()) do
    local = DateTime.add(utc, @montevideo_offset)
    today = now |> DateTime.add(@montevideo_offset) |> DateTime.to_date()

    day =
      case Date.diff(today, DateTime.to_date(local)) do
        0 -> "hoy"
        1 -> "ayer"
        _ -> "el #{local.day} #{Enum.at(@months, local.month - 1)}"
      end

    "#{day} a las #{clock(local)}"
  end

  @doc "Goal difference with its sign: `+8`, `0`, `−3` (a true minus sign)."
  def signed(number) when number > 0, do: "+#{number}"
  def signed(number) when number < 0, do: "−#{-number}"
  def signed(0), do: "0"

  defp clock(local) do
    hours = local.hour |> Integer.to_string() |> String.pad_leading(2, "0")
    minutes = local.minute |> Integer.to_string() |> String.pad_leading(2, "0")
    "#{hours}:#{minutes}"
  end
end
