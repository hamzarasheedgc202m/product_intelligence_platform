defmodule Pip.ProductResearch.ProfileFinancials do
  @moduledoc "Profile section: profile_financials."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_financials" do
    field :projected_monthly_revenue_sar, :decimal
    field :projected_annual_revenue_sar, :decimal
    field :gross_margin_pct, :decimal
    field :net_margin_pct, :decimal
    field :break_even_units, :integer
    field :roi_pct, :decimal
    field :payback_period_months, :integer
    field :financial_assumptions, :string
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
      :projected_monthly_revenue_sar,
      :projected_annual_revenue_sar,
      :gross_margin_pct,
      :net_margin_pct,
      :break_even_units,
      :roi_pct,
      :payback_period_months,
      :financial_assumptions,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
