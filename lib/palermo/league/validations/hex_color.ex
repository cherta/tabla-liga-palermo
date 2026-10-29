defmodule Palermo.League.Validations.HexColor do
  @moduledoc "Requires the given attributes, when set, to be colours like `#c8102e`."

  use Ash.Resource.Validation

  @impl true
  def init(opts), do: {:ok, opts}

  @impl true
  def validate(changeset, opts, _context) do
    Enum.reduce_while(opts[:attributes], :ok, fn attribute, :ok ->
      value = Ash.Changeset.get_attribute(changeset, attribute)

      if is_nil(value) or hex?(value),
        do: {:cont, :ok},
        else: {:halt, {:error, field: attribute, message: "must be a colour like #c8102e"}}
    end)
  end

  defp hex?("#" <> digits) when byte_size(digits) == 6,
    do: match?({:ok, _}, Base.decode16(digits, case: :mixed))

  defp hex?(_value), do: false
end
