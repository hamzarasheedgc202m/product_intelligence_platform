defmodule Pip.ProductResearch.ProfileProcurement do
  @moduledoc "Profile section: profile_procurement."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_procurement" do
    field :lead_time_days, :integer
    field :production_capacity_monthly, :integer
    field :preferred_supplier_id, :binary_id
    field :alternative_suppliers, {:array, :string}, default: []
    field :procurement_risk_level, Ecto.Enum, values: [:low, :medium, :high], default: :medium
    field :import_export_restrictions, :string
    field :custom_duty_pct, :decimal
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
      :lead_time_days,
      :production_capacity_monthly,
      :preferred_supplier_id,
      :alternative_suppliers,
      :procurement_risk_level,
      :import_export_restrictions,
      :custom_duty_pct,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
