defmodule Pip.ProductResearch.ProfileFutureGrowth do
  @moduledoc "Profile section: profile_future_growth."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_future_growth" do
    field :expansion_markets, {:array, :string}, default: []
    field :product_line_extensions, :string
    field :year1_target_units, :integer
    field :year2_target_units, :integer
    field :year3_target_units, :integer
    field :growth_strategy, :string
    field :innovation_roadmap, :string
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
      :expansion_markets,
      :product_line_extensions,
      :year1_target_units,
      :year2_target_units,
      :year3_target_units,
      :growth_strategy,
      :innovation_roadmap,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
