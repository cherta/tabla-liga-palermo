defmodule Palermo.Ingest.CSV do
  @moduledoc """
  Minimal RFC 4180-style parser matching the legacy scraper: quoted cells,
  doubled quotes, and `\\n`, `\\r` or `\\r\\n` row breaks. Cells stay unmodified.
  """

  def parse(csv) when is_binary(csv), do: parse(csv, [], [], [], false)

  defp parse(<<?", ?", rest::binary>>, rows, row, cell, true),
    do: parse(rest, rows, row, [cell, ?"], true)

  defp parse(<<?", rest::binary>>, rows, row, cell, quoted?),
    do: parse(rest, rows, row, cell, not quoted?)

  defp parse(<<?,, rest::binary>>, rows, row, cell, false),
    do: parse(rest, rows, [finish(cell) | row], [], false)

  defp parse(<<?\r, ?\n, rest::binary>>, rows, row, cell, false),
    do: parse(rest, [end_row(row, cell) | rows], [], [], false)

  defp parse(<<char, rest::binary>>, rows, row, cell, false) when char in [?\n, ?\r],
    do: parse(rest, [end_row(row, cell) | rows], [], [], false)

  defp parse(<<char, rest::binary>>, rows, row, cell, quoted?),
    do: parse(rest, rows, row, [cell, char], quoted?)

  defp parse(<<>>, rows, row, cell, _quoted?) do
    rows = if IO.iodata_length(cell) > 0 or row != [], do: [end_row(row, cell) | rows], else: rows
    Enum.reverse(rows)
  end

  defp end_row(row, cell), do: Enum.reverse([finish(cell) | row])
  defp finish(cell), do: IO.iodata_to_binary(cell)
end
