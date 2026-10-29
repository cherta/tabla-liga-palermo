defmodule PalermoWeb.Kit do
  @moduledoc """
  Turns a club kit (`Palermo.League.Kits.kit/1`) into CSS custom properties:
  the shirt's body, sleeves and trim (see `.kit` in `app.css`), and the
  background of the club's sticker card. Unknown kits draw a neutral grey shirt.
  """

  @unknown %{style: :unknown, colors: ["#d5d9e2", "#eceef3", "#c3c8d3"]}

  @doc "`--kit-body`, `--kit-sleeves` and `--kit-trim` for a shirt."
  def shirt_style(kit) do
    %{style: style, colors: colors} = kit || @unknown
    [primary | _] = colors

    "--kit-body:#{body(style, colors)};--kit-sleeves:#{sleeves(style, colors)};--kit-trim:#{trim(colors, primary)}"
  end

  @doc "`--card` for the sticker card behind a club's shirt."
  def card_style(kit) do
    %{style: style, colors: colors} = kit || @unknown
    "--card:#{card(style, colors)}"
  end

  defp body(:stripes, colors), do: bands("90deg", colors, "%")
  defp body(:hoops, colors), do: bands("180deg", colors, "%")
  defp body(:band, [first, second | _]), do: band(first, second, "33% 49%")
  defp body(:sash, colors), do: sash(colors)
  defp body(:halves, [first, second | _]), do: halves(first, second)
  defp body(:chevron, [first, second | _]), do: chevron(first, second)
  defp body(_style, [first | _]), do: first

  defp sleeves(:sleeves, [_first, second | _]), do: second
  defp sleeves(:band, [first, second | _]), do: band(first, second, "33% 49%")
  defp sleeves(:hoops, colors), do: bands("180deg", colors, "%")
  defp sleeves(:halves, [first, second | _]), do: halves(first, second)
  defp sleeves(_style, [first | _]), do: first

  defp trim([_first, _second, third], _primary), do: third
  defp trim([_first, second], _primary), do: second
  defp trim([_first], primary), do: "color-mix(in srgb,#{primary} 70%,#000)"

  defp card(:stripes, colors), do: bands("90deg", colors, "px")
  defp card(:hoops, colors), do: bands("180deg", colors, "px")
  defp card(:band, [first, second | _]), do: band(first, second, "36% 56%")
  defp card(:sash, colors), do: sash(colors)
  defp card(:halves, [first, second | _]), do: halves(first, second)
  defp card(:chevron, [first, second | _]), do: chevron(first, second)

  defp card(_style, [first | _]),
    do:
      "repeating-linear-gradient(135deg,#{first} 0 14px,color-mix(in srgb,#{first} 84%,#000) 14px 28px)"

  # Primary and secondary bands, repeated: eight on a shirt, 26px on a card.
  # A third colour trims the collar instead.
  defp bands(angle, colors, unit) do
    colors = Enum.take(colors, 2)
    width = if unit == "%", do: 100 / (4 * length(colors)), else: 26

    stops =
      colors
      |> Enum.with_index()
      |> Enum.map_join(",", fn {color, i} ->
        "#{color} #{round2(i * width)}#{unit} #{round2((i + 1) * width)}#{unit}"
      end)

    "repeating-linear-gradient(#{angle},#{stops})"
  end

  # A band from the right shoulder to the left hip, edged in the third colour.
  defp sash([first, second, third | _]),
    do:
      "linear-gradient(to bottom right,#{first} 0 34%,#{third} 34% 37%,#{second} 37% 55%,#{third} 55% 58%,#{first} 58%)"

  defp sash([first, second | _]),
    do: "linear-gradient(to bottom right,#{first} 0 36%,#{second} 36% 56%,#{first} 56%)"

  defp sash([first]), do: first

  # One horizontal stripe across the chest, through the sleeves.
  defp band(first, second, span) do
    [from, to] = String.split(span)
    "linear-gradient(180deg,#{first} 0 #{from},#{second} #{from} #{to},#{first} #{to})"
  end

  defp halves(first, second), do: "linear-gradient(90deg,#{first} 50%,#{second} 50%)"

  defp chevron(first, second) do
    arm = "transparent 0 40%,#{second} 40% 60%,transparent 60%"

    "linear-gradient(to bottom right,#{arm}) left top/50% 64% no-repeat," <>
      "linear-gradient(to bottom left,#{arm}) right top/50% 64% no-repeat,#{first}"
  end

  defp round2(number), do: Float.round(number / 1, 2)
end
