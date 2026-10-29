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

  test "update times read relative to today in Montevideo" do
    now = ~U[2026-10-29 15:00:00Z]

    assert Format.updated(~U[2026-10-29 14:05:00Z], now) == "hoy a las 11:05"
    assert Format.updated(~U[2026-10-29 02:05:00Z], now) == "ayer a las 23:05"
    assert Format.updated(~U[2026-04-05 23:30:00Z], now) == "el 5 abr a las 20:30"
  end

  test "goal differences carry their sign" do
    assert Format.signed(8) == "+8"
    assert Format.signed(0) == "0"
    assert Format.signed(-3) == "−3"
  end
end
