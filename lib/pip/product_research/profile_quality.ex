defmodule Pip.ProductResearch.ProfileQuality do
  @moduledoc "Profile section: profile_quality."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_quality" do
    field :quality_standards, {:array, :string}, default: []
    field :certifications_held, {:array, :string}, default: []
    field :shelf_life_days, :integer
    field :quality_grade, :string
    field :testing_requirements, :string
    field :defect_tolerance_pct, :decimal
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
      :quality_standards,
      :certifications_held,
      :shelf_life_days,
      :quality_grade,
      :testing_requirements,
      :defect_tolerance_pct,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
