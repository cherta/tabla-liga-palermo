defmodule Palermo.League.Kits do
  @moduledoc """
  Club kits: the styles a shirt can have, and the kits we know for the league's
  clubs (`priv/data/club_kits.json`, with the evidence behind each). Known kits
  only fill clubs that have none, so an edited kit is never overwritten.
  """

  require Ash.Query

  alias Palermo.League.Club

  @styles [:solid, :sleeves, :stripes, :hoops, :center_stripe, :sash, :halves, :chevron]

  @path Path.join(:code.priv_dir(:palermo), "data/club_kits.json")
  @external_resource @path
  @known @path
         |> File.read!()
         |> Jason.decode!()
         |> Map.new(fn kit ->
           {kit["team"],
            %{
              kit_style: String.to_existing_atom(kit["style"]),
              primary_color: Enum.at(kit["colors"], 0),
              secondary_color: Enum.at(kit["colors"], 1),
              third_color: Enum.at(kit["colors"], 2)
            }}
         end)

  @doc "Shirt styles, from plainest to busiest."
  def styles, do: @styles

  @doc "The kit we know for a club name, as `update_club_kit` input, or nil."
  def known(name), do: Map.get(@known, name)

  @doc """
  Gives every club of the division without a kit its known one. Returns the
  number of clubs updated.
  """
  def fill_missing(division_id) do
    Club
    |> Ash.Query.filter(division_id == ^division_id and is_nil(kit_style))
    |> Ash.read!()
    |> Enum.filter(&known(&1.name))
    |> Enum.map(fn club ->
      # Callers may hold a transaction; clubs have no notifiers to tell.
      {:ok, _club, _notifications} =
        Palermo.League.update_club_kit(club, known(club.name), return_notifications?: true)
    end)
    |> length()
  end

  @doc "A club's kit for display: `%{style:, colors: [primary | rest]}`, or nil when unknown."
  def kit(%Club{kit_style: nil}), do: nil

  def kit(%Club{} = club) do
    %{
      style: club.kit_style,
      colors: Enum.reject([club.primary_color, club.secondary_color, club.third_color], &is_nil/1)
    }
  end
end
