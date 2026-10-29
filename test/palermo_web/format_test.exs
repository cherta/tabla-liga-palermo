defmodule PalermoWeb.FormatTest do
  use ExUnit.Case, async: true

  alias PalermoWeb.Format

  test "dates read as day, Spanish month and year" do
    assert Format.date("2026-04-05") == "5 abr 2026"
    assert Format.date("a confirmar") == "a confirmar"
  end

  test "times are shown in Montevideo, UTC−03:00" do
    assert Format.datetime(~U[2026-10-29 02:05:00Z]) == "28 oct 2026, 23:05"
  end
end
