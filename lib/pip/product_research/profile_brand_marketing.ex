defmodule Pip.ProductResearch.ProfileBrandMarketing do
  @moduledoc "Profile section: profile_brand_marketing."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_brand_marketing" do
    field :brand_positioning, :string
    field :marketing_channels, {:array, :string}, default: []
    field :digital_presence, :map
    field :packaging_design_ready, :boolean, default: false
    field :influencer_strategy, :string
    field :promotional_budget_sar, :decimal
    field :launch_strategy, :string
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
      :brand_positioning,
      :marketing_channels,
      :digital_presence,
      :packaging_design_ready,
      :influencer_strategy,
      :promotional_budget_sar,
      :launch_strategy,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
