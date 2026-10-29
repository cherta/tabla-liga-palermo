defmodule Palermo.League.SourceSnapshot do
  @moduledoc """
  A sheet body as fetched, kept whenever it changed. Lets a parser fix be
  replayed over history without asking the league for old versions.
  """

  use Ash.Resource, otp_app: :palermo, domain: Palermo.League, data_layer: AshPostgres.DataLayer

  postgres do
    table "source_snapshots"
    repo Palermo.Repo

    references do
      reference :division, on_delete: :delete
    end
  end

  actions do
    defaults [:read]

    create :create do
      primary? true
      accept [:division_id, :url, :sha256, :body]
    end
  end

  attributes do
    uuid_primary_key :id
    attribute :url, :string, allow_nil?: false, public?: true
    attribute :sha256, :string, allow_nil?: false, public?: true
    attribute :body, :string, allow_nil?: false
    create_timestamp :fetched_at
  end

  relationships do
    belongs_to :division, Palermo.League.Division, allow_nil?: false, public?: true
  end
end
