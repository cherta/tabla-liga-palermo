defmodule Palermo.League.Category do
  @moduledoc "An age category (`2020`, `SUB13`), shared by every division."

  use Ash.Resource, otp_app: :palermo, domain: Palermo.League, data_layer: AshPostgres.DataLayer

  postgres do
    table "categories"
    repo Palermo.Repo
  end

  actions do
    defaults [:read]

    create :upsert do
      accept [:name]
      upsert? true
      upsert_identity :unique_name
      upsert_fields [:name]
    end
  end

  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true
    timestamps()
  end

  identities do
    identity :unique_name, [:name]
  end
end
