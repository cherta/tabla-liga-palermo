defmodule Palermo.Ingest.Cells do
  @moduledoc "Cell cleaning and name normalization shared by the sheet parsers."

  @external_team_aliases %{
    "DEPORTIVO ORIENTAL" => "DEP.ORIENTAL",
    "ESTUDIANTES" => "EST. DE LA UNION",
    "NUEVO AMANECER" => "NVO. AMANECER",
    "RINCON DE REDUCTO" => "R.DEL REDUCTO",
    "SUR 200" => "SUR2000",
    "SUR 2000" => "SUR2000"
  }

  @doc "Replaces non-breaking spaces and trims whitespace, including byte order marks."
  def clean(nil), do: ""

  def clean(value) do
    value
    |> to_string()
    |> String.replace(" ", " ")
    |> then(&Regex.replace(~r/\A[\s\x{FEFF}]+|[\s\x{FEFF}]+\z/u, &1, ""))
  end

  def to_number(value) do
    cleaned = clean(value)
    if Regex.match?(~r/\A-?[0-9]+\z/, cleaned), do: String.to_integer(cleaned)
  end

  @doc "Upcases a category and folds the women's `F13` style into `SUB13`."
  def normalize_category(value) do
    value |> clean() |> String.upcase() |> then(&Regex.replace(~r/\AF([0-9]+)\z/, &1, "SUB\\1"))
  end

  def normalize_team(value), do: Regex.replace(~r/\s+/u, clean(value), " ")

  @doc "Maps a team's own spelling of rival names to the league's spelling."
  def normalize_external_team(value) do
    team = value |> normalize_team() |> String.upcase()
    Map.get(@external_team_aliases, team, team)
  end

  def team_name?(value) do
    value != "," and Regex.match?(~r/[A-ZÁÉÍÓÚÑ]/iu, value) and
      not Regex.match?(~r/\A[0-9]+\z/, value)
  end

  @doc "Order-independent key for a pairing of two teams."
  def pair_key(a, b), do: [normalize_team(a), normalize_team(b)] |> Enum.sort() |> Enum.join("::")

  @doc "Turns `d/m/yyyy` into ISO `yyyy-mm-dd`; other text passes through."
  def normalize_date(value) do
    cleaned = clean(value)

    case Regex.run(~r/\A([0-9]{1,2})\/([0-9]{1,2})\/([0-9]{4})\z/, cleaned) do
      [_, day, month, year] ->
        "#{year}-#{String.pad_leading(month, 2, "0")}-#{String.pad_leading(day, 2, "0")}"

      nil ->
        if cleaned == "", do: nil, else: cleaned
    end
  end
end
