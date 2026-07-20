defmodule Pip.ProductResearch.ProfileRiskAnalysis do
  @moduledoc "Profile section: profile_risk_analysis."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_risk_analysis" do
    field :supply_risk_score, :integer
    field :market_risk_score, :integer
    field :regulatory_risk_score, :integer
    field :financial_risk_score, :integer

    field :overall_risk_level, Ecto.Enum,
      values: [:low, :medium, :high, :critical],
      default: :medium

    field :risk_mitigation_plan, :string
    field :risk_notes, :string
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
      :supply_risk_score,
      :market_risk_score,
      :regulatory_risk_score,
      :financial_risk_score,
      :overall_risk_level,
      :risk_mitigation_plan,
      :risk_notes,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
