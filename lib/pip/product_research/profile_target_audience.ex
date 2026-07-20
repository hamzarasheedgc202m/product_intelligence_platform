defmodule Pip.ProductResearch.ProfileTargetAudience do
  @moduledoc "Profile section: profile_target_audience."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_target_audience" do
    field :age_range_min, :integer
    field :age_range_max, :integer
    field :gender_focus, Ecto.Enum, values: [:all, :male, :female], default: :all
    field :income_bracket, :string
    field :lifestyle_tags, {:array, :string}, default: []
    field :geographic_focus, {:array, :string}, default: []
    field :channel_preference, {:array, :string}, default: []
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
      :age_range_min,
      :age_range_max,
      :gender_focus,
      :income_bracket,
      :lifestyle_tags,
      :geographic_focus,
      :channel_preference,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
