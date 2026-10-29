defmodule Palermo.League.Standing do
  @moduledoc """
  A row of an official table as published. A nil category is the division's
  general table. Official tables can include sanctions and games missing from
  the results sheet, so they are stored rather than derived.
  """

  use Ash.Resource, otp_app: :palermo, domain: Palermo.League, data_layer: AshPostgres.DataLayer

  postgres do
    table "standings"
    repo Palermo.Repo

    references do
      reference :division, on_delete: :delete
      reference :club, on_delete: :delete
      reference :category, on_delete: :restrict
    end
  end

  actions do
    defaults [:read, :destroy]

    create :create do
      primary? true

      accept [
        :division_id,
        :competition,
        :category_id,
        :club_id,
        :position,
        :played,
        :won,
        :drawn,
        :lost,
        :goals_for,
        :goals_against,
        :points,
        :goal_difference
      ]
    end
  end

  attributes do
    uuid_primary_key :id

    attribute :competition, :atom,
      allow_nil?: false,
      public?: true,
      constraints: [one_of: [:apertura, :clausura, :anual]]

    attribute :position, :integer, allow_nil?: false, public?: true
    attribute :played, :integer, allow_nil?: false, public?: true
    attribute :won, :integer, allow_nil?: false, public?: true
    attribute :drawn, :integer, allow_nil?: false, public?: true
    attribute :lost, :integer, allow_nil?: false, public?: true
    attribute :goals_for, :integer, allow_nil?: false, public?: true
    attribute :goals_against, :integer, allow_nil?: false, public?: true
    attribute :points, :integer, allow_nil?: false, public?: true
    attribute :goal_difference, :integer, allow_nil?: false, public?: true
    timestamps()
  end

  relationships do
    belongs_to :division, Palermo.League.Division, allow_nil?: false, public?: true
    belongs_to :category, Palermo.League.Category, public?: true
    belongs_to :club, Palermo.League.Club, allow_nil?: false, public?: true
  end

  identities do
    identity :one_per_table, [:division_id, :competition, :category_id, :club_id],
      nils_distinct?: false
  end
end
