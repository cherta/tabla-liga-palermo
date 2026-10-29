defmodule Palermo.League.Club do
  @moduledoc "A club in a division, under the league's spelling of its name."

  use Ash.Resource, otp_app: :palermo, domain: Palermo.League, data_layer: AshPostgres.DataLayer

  postgres do
    table "clubs"
    repo Palermo.Repo

    references do
      reference :division, on_delete: :delete
    end
  end

  actions do
    defaults [:read]

    create :upsert do
      accept [:division_id, :name]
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

  relationships do
    belongs_to :division, Palermo.League.Division, allow_nil?: false, public?: true
  end

  identities do
    identity :unique_name, [:division_id, :name]
  end
end
