defmodule Palermo.League do
  @moduledoc """
  Official league data imported from the published sheets: divisions, clubs,
  categories, fixtures with one game per category, and the official tables.
  """

  use Ash.Domain, otp_app: :palermo

  resources do
    resource Palermo.League.Division do
      define :upsert_division, action: :upsert
      define :list_divisions, action: :read
      define :get_division, action: :read, get_by: [:slug]
    end

    resource Palermo.League.Category

    resource Palermo.League.Club do
      define :update_club_kit, action: :update_kit
    end

    resource Palermo.League.Fixture
    resource Palermo.League.Game
    resource Palermo.League.Standing
    resource Palermo.League.SourceSnapshot
  end
end
