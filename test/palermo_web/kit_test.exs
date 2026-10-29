defmodule PalermoWeb.KitTest do
  use ExUnit.Case, async: true

  alias PalermoWeb.Kit

  test "each style draws its own pattern" do
    colors = ["#c8102e", "#111111"]

    assert Kit.shirt_style(%{style: :stripes, colors: colors}) =~
             "--kit-body:repeating-linear-gradient(90deg,#c8102e 0.0% 12.5%,#111111 12.5% 25.0%)"

    assert Kit.shirt_style(%{style: :hoops, colors: colors}) =~ "repeating-linear-gradient(180deg"
    assert Kit.shirt_style(%{style: :sleeves, colors: colors}) =~ "--kit-sleeves:#111111"

    assert Kit.card_style(%{style: :halves, colors: colors}) =~
             "linear-gradient(90deg,#c8102e 50%"
  end

  test "stripes and hoops alternate two colours and put the third on the collar" do
    style = Kit.shirt_style(%{style: :hoops, colors: ["#5aa9e6", "#d71920", "#111111"]})

    assert style =~
             "--kit-body:repeating-linear-gradient(180deg,#5aa9e6 0.0% 12.5%,#d71920 12.5% 25.0%)"

    assert style =~ "--kit-trim:#111111"

    refute Kit.card_style(%{style: :stripes, colors: ["#5aa9e6", "#d71920", "#111111"]}) =~
             "#111111"
  end

  test "the third colour trims the shirt, or the second when there are two" do
    assert Kit.shirt_style(%{style: :solid, colors: ["#c8102e", "#111111", "#d4a017"]}) =~
             "--kit-trim:#d4a017"

    assert Kit.shirt_style(%{style: :solid, colors: ["#c8102e", "#111111"]}) =~
             "--kit-trim:#111111"
  end

  test "unknown kits draw a grey shirt" do
    assert Kit.shirt_style(nil) =~ "--kit-body:#d5d9e2"
  end
end
