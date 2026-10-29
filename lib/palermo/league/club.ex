defmodule Palermo.League.Club do
  @moduledoc """
  A club in a division, under the league's spelling of its name, with its kit:
  a style and up to three colours that the pages draw its shirt with. The
  import never touches the kit; `Palermo.League.Kits` fills in known kits for
  clubs that have none.
  """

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

    update :update_kit do
      accept [:kit_style, :primary_color, :secondary_color, :third_color]
      require_atomic? false

      validate {Palermo.League.Validations.HexColor,
                attributes: [:primary_color, :secondary_color, :third_color]}

      validate present(:primary_color), where: present(:kit_style)
    end
  end

  attributes do
    uuid_primary_key :id
    attribute :name, :string, allow_nil?: false, public?: true

    attribute :kit_style, :atom,
      public?: true,
      constraints: [one_of: Palermo.League.Kits.styles()],
      description: "How the shirt combines its colours; nil while the kit is unknown."

    attribute :primary_color, :string, public?: true
    attribute :secondary_color, :string, public?: true
    attribute :third_color, :string, public?: true
    timestamps()
  end

  relationships do
    belongs_to :division, Palermo.League.Division, allow_nil?: false, public?: true
  end

  identities do
    identity :unique_name, [:division_id, :name]
  end
end
