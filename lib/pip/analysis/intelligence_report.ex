defmodule Pip.Analysis.IntelligenceReport do
  @moduledoc """
  Final compiled intelligence report for a product.
  Written by Worker 15 (AI Recommendation) after all others complete.
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "product_intelligence_reports" do
    field :product_name, :string

    # ── Scores ──────────────────────────────────────────────
    field :overall_score, :integer
    field :demand_score, :integer
    field :competition_score, :integer
    field :supplier_score, :integer
    field :availability_score, :integer
    field :price_stability_score, :integer
    field :storage_score, :integer
    field :packaging_score, :integer
    field :marketing_score, :integer
    field :risk_score, :integer
    field :growth_score, :integer
    field :trend_score, :integer
    field :brand_opportunity_score, :integer

    # ── Recommendation ───────────────────────────────────────
    field :recommendation, :string
    field :confidence_score, :integer

    # ── Pricing ──────────────────────────────────────────────
    field :retail_price_low, :decimal
    field :retail_price_high, :decimal
    field :retail_price_avg, :decimal
    field :wholesale_price_low, :decimal
    field :wholesale_price_high, :decimal
    field :estimated_gross_margin, :decimal
    field :estimated_net_margin, :decimal
    field :estimated_roi, :decimal

    # ── Classification ───────────────────────────────────────
    field :category, :string
    field :subcategory, :string
    field :product_type, :string
    field :industry, :string
    field :keywords, {:array, :string}
    field :synonyms, {:array, :string}

    # ── Market ───────────────────────────────────────────────
    field :trend_direction, :string
    field :trend_period, :string
    field :seasonality, :string
    field :target_audience, :string
    field :risk_level, :string

    # ── Storage ──────────────────────────────────────────────
    field :storage_type, :string
    field :storage_temp, :string
    field :shelf_life, :string

    # ── AI Narrative ─────────────────────────────────────────
    field :executive_summary, :string
    field :swot_analysis, :map
    field :business_opportunity, :string
    field :risk_summary, :string
    field :marketing_strategy, :string
    field :launch_strategy, :string
    field :pricing_recommendation, :string

    field :full_report_data, :map, default: %{}

    belongs_to :run, Pip.Analysis.AnalysisRun, foreign_key: :run_id

    timestamps(type: :utc_datetime_usec)
  end

  @recommendations ~w(launch_immediately launch_later research_more reject)

  def changeset(report, attrs) do
    report
    |> cast(attrs, [
      :run_id,
      :product_name,
      :overall_score,
      :demand_score,
      :competition_score,
      :supplier_score,
      :availability_score,
      :price_stability_score,
      :storage_score,
      :packaging_score,
      :marketing_score,
      :risk_score,
      :growth_score,
      :trend_score,
      :brand_opportunity_score,
      :recommendation,
      :confidence_score,
      :retail_price_low,
      :retail_price_high,
      :retail_price_avg,
      :wholesale_price_low,
      :wholesale_price_high,
      :estimated_gross_margin,
      :estimated_net_margin,
      :estimated_roi,
      :category,
      :subcategory,
      :product_type,
      :industry,
      :keywords,
      :synonyms,
      :trend_direction,
      :trend_period,
      :seasonality,
      :target_audience,
      :risk_level,
      :storage_type,
      :storage_temp,
      :shelf_life,
      :executive_summary,
      :swot_analysis,
      :business_opportunity,
      :risk_summary,
      :marketing_strategy,
      :launch_strategy,
      :pricing_recommendation,
      :full_report_data
    ])
    |> validate_required([:run_id, :product_name])
    |> validate_inclusion(:recommendation, @recommendations ++ [nil])
    |> validate_number(:overall_score, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
    |> validate_number(:confidence_score, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
  end
end
