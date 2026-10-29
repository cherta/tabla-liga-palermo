defmodule Palermo.League.Fixture do
  @moduledoc """
  Two clubs meeting on one fecha of a competition. Every category they field
  plays that day, so the fixture holds one game per category.
  """

  use Ash.Resource, otp_app: :palermo, domain: Palermo.League, data_layer: AshPostgres.DataLayer

  postgres do
    table "fixtures"
    repo Palermo.Repo

    references do
      reference :division, on_delete: :delete
      reference :home_club, on_delete: :delete
      reference :away_club, on_delete: :delete
    end
  end

  actions do
    defaults [:read, :destroy]

    create :upsert do
      accept [
        :division_id,
        :competition,
        :round,
        :round_number,
        :home_club_id,
        :away_club_id,
        :position
      ]

      upsert? true
      upsert_identity :official
      upsert_fields [:round_number, :position, :updated_at]
    end
  end

  attributes do
    uuid_primary_key :id

    attribute :competition, :atom,
      allow_nil?: false,
      public?: true,
      constraints: [one_of: [:apertura, :clausura]]

    attribute :round, :string,
      allow_nil?: false,
      public?: true,
      description: "As published, e.g. `8ª fecha`"

    attribute :round_number, :integer, public?: true

    attribute :position, :integer,
      allow_nil?: false,
      description: "Order within the results sheet"

    timestamps()
  end

  relationships do
    belongs_to :division, Palermo.League.Division, allow_nil?: false, public?: true
    belongs_to :home_club, Palermo.League.Club, allow_nil?: false, public?: true
    belongs_to :away_club, Palermo.League.Club, allow_nil?: false, public?: true
    has_many :games, Palermo.League.Game
  end

  identities do
    identity :official, [:division_id, :competition, :round, :home_club_id, :away_club_id]
  end
end
