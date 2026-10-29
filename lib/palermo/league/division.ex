defmodule Palermo.League.Division do
  @moduledoc "A division (Serie A, Serie B) in one season, with its import bookkeeping."

  use Ash.Resource, otp_app: :palermo, domain: Palermo.League, data_layer: AshPostgres.DataLayer

  postgres do
    table "divisions"
    repo Palermo.Repo
  end

  actions do
    defaults [:read]

    create :upsert do
      accept [:slug, :name, :season]
      upsert? true
      upsert_identity :unique_slug
      upsert_fields [:name]
    end

    update :record_check do
      accept [:checked_at, :changed_at, :source_hashes]
    end

    update :record_standings_check do
      accept [:standings_check]
    end
  end

  attributes do
    uuid_primary_key :id
    attribute :slug, :string, allow_nil?: false, public?: true
    attribute :name, :string, allow_nil?: false, public?: true
    attribute :season, :integer, allow_nil?: false, public?: true

    attribute :checked_at, :utc_datetime_usec,
      public?: true,
      description: "Last successful fetch of the sheets"

    attribute :changed_at, :utc_datetime_usec,
      public?: true,
      description: "Last fetch whose sheets differed from the previous import"

    attribute :source_hashes, :map,
      default: %{},
      allow_nil?: false,
      description: "SHA-256 of each source URL's body at the last import"

    attribute :standings_check, :map,
      public?: true,
      description: "Differences between the official tables and tables computed from results"

    timestamps()
  end

  relationships do
    has_many :clubs, Palermo.League.Club
    has_many :fixtures, Palermo.League.Fixture
    has_many :standings, Palermo.League.Standing
  end

  identities do
    identity :unique_slug, [:season, :slug]
  end
end
