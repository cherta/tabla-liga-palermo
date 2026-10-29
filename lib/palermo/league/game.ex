defmodule Palermo.League.Game do
  @moduledoc "One category's match within a fixture, with its official score."

  use Ash.Resource, otp_app: :palermo, domain: Palermo.League, data_layer: AshPostgres.DataLayer

  postgres do
    table "games"
    repo Palermo.Repo

    references do
      reference :fixture, on_delete: :delete
      reference :category, on_delete: :restrict
    end
  end

  actions do
    defaults [:read, :destroy]

    create :upsert do
      accept [:fixture_id, :category_id, :home_goals, :away_goals, :details]
      upsert? true
      upsert_identity :one_per_category
      upsert_fields [:home_goals, :away_goals, :details, :updated_at]
    end
  end

  attributes do
    uuid_primary_key :id
    attribute :home_goals, :integer, allow_nil?: false, public?: true
    attribute :away_goals, :integer, allow_nil?: false, public?: true

    attribute :details, :map,
      public?: true,
      description: "Date, venue and scorers from a team's own sheet, when one is published"

    timestamps()
  end

  relationships do
    belongs_to :fixture, Palermo.League.Fixture, allow_nil?: false, public?: true
    belongs_to :category, Palermo.League.Category, allow_nil?: false, public?: true
  end

  identities do
    identity :one_per_category, [:fixture_id, :category_id]
  end
end
