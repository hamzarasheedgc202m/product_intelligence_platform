defmodule Pip.ProductResearch.ProductProfile do
  @moduledoc """
  ProductProfile — the root record for a product's 14-section profile.

  Each section is stored in its own table and linked back here.
  The profile tracks overall completion percentage and version number.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "product_profiles" do
    field :completion_percentage, :integer, default: 0
    field :version_number, :integer, default: 1
    field :notes, :string
    field :last_saved_at, :utc_datetime_usec

    belongs_to :product, Pip.Catalog.Product
    belongs_to :created_by_user, Pip.Accounts.User, foreign_key: :created_by

    # Section associations (one-to-one) — all use profile_id as the foreign key
    has_one :basic_info, Pip.ProductResearch.ProfileBasicInfo, foreign_key: :profile_id
    has_one :quality, Pip.ProductResearch.ProfileQuality, foreign_key: :profile_id
    has_one :pricing, Pip.ProductResearch.ProfilePricing, foreign_key: :profile_id
    has_one :procurement, Pip.ProductResearch.ProfileProcurement, foreign_key: :profile_id
    has_one :storage, Pip.ProductResearch.ProfileStorage, foreign_key: :profile_id
    has_one :packaging, Pip.ProductResearch.ProfilePackaging, foreign_key: :profile_id
    has_one :demand, Pip.ProductResearch.ProfileDemand, foreign_key: :profile_id
    has_one :target_audience, Pip.ProductResearch.ProfileTargetAudience, foreign_key: :profile_id
    has_one :compliance, Pip.ProductResearch.ProfileCompliance, foreign_key: :profile_id

    has_one :inventory_planning, Pip.ProductResearch.ProfileInventoryPlanning,
      foreign_key: :profile_id

    has_one :brand_marketing, Pip.ProductResearch.ProfileBrandMarketing, foreign_key: :profile_id
    has_one :risk_analysis, Pip.ProductResearch.ProfileRiskAnalysis, foreign_key: :profile_id
    has_one :financials, Pip.ProductResearch.ProfileFinancials, foreign_key: :profile_id
    has_one :future_growth, Pip.ProductResearch.ProfileFutureGrowth, foreign_key: :profile_id
    has_many :versions, Pip.ProductResearch.ProfileVersion, foreign_key: :profile_id

    timestamps()
  end

  def changeset(profile, attrs) do
    profile
    |> cast(attrs, [
      :product_id,
      :created_by,
      :completion_percentage,
      :version_number,
      :notes,
      :last_saved_at
    ])
    |> validate_required([:product_id])
    |> unique_constraint(:product_id)
    |> validate_number(:completion_percentage,
      greater_than_or_equal_to: 0,
      less_than_or_equal_to: 100
    )
  end
end
