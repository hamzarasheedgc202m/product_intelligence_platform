defmodule Pip.ProductResearch.ProfileCompliance do
  @moduledoc "Profile section: profile_compliance."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_compliance" do
    field :regulatory_approvals, {:array, :string}, default: []
    field :restricted_ingredients, :string

    field :halal_status, Ecto.Enum,
      values: [:certified, :not_applicable, :pending, :not_certified],
      default: :not_applicable

    field :country_restrictions, {:array, :string}, default: []
    field :import_license_required, :boolean, default: false
    field :compliance_notes, :string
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
      :regulatory_approvals,
      :restricted_ingredients,
      :halal_status,
      :country_restrictions,
      :import_license_required,
      :compliance_notes,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
