defmodule Pip.ProductResearch.ProfilePackaging do
  @moduledoc "Profile section: profile_packaging."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_packaging" do
    field :primary_packaging_type, :string
    field :secondary_packaging_type, :string
    field :units_per_carton, :integer
    field :carton_weight_kg, :decimal
    field :carton_dimensions_cm, :map
    field :barcode_type, :string
    field :labelling_requirements, :string
    field :recyclable, :boolean, default: false
    field :saved_by, :binary_id
    field :notes, :string

    belongs_to :profile, Pip.ProductResearch.ProductProfile

    timestamps()
  end

  @doc "Changeset for this profile section."
  def changeset(section, attrs) do
    section
    |> cast(attrs, [
      :profile_id,
      :primary_packaging_type,
      :secondary_packaging_type,
      :units_per_carton,
      :carton_weight_kg,
      :carton_dimensions_cm,
      :barcode_type,
      :labelling_requirements,
      :recyclable,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
