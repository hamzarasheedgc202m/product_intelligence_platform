defmodule Pip.Repo.Migrations.CreateProductIntelligenceReports do
  use Ecto.Migration

  def change do
    create table(:product_intelligence_reports, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :run_id, references(:product_analysis_runs, type: :binary_id, on_delete: :delete_all),
        null: false

      add :product_name, :string, null: false

      # ── Scores (0–100) ─────────────────────────────────────
      add :overall_score, :integer
      add :demand_score, :integer
      add :competition_score, :integer
      add :supplier_score, :integer
      add :availability_score, :integer
      add :price_stability_score, :integer
      add :storage_score, :integer
      add :packaging_score, :integer
      add :marketing_score, :integer
      add :risk_score, :integer
      add :growth_score, :integer
      add :trend_score, :integer
      add :brand_opportunity_score, :integer

      # ── Recommendation ─────────────────────────────────────
      add :recommendation, :string
      # launch_immediately | launch_later | research_more | reject
      add :confidence_score, :integer

      # ── Pricing ────────────────────────────────────────────
      add :retail_price_low, :decimal, precision: 10, scale: 2
      add :retail_price_high, :decimal, precision: 10, scale: 2
      add :retail_price_avg, :decimal, precision: 10, scale: 2
      add :wholesale_price_low, :decimal, precision: 10, scale: 2
      add :wholesale_price_high, :decimal, precision: 10, scale: 2
      add :estimated_gross_margin, :decimal, precision: 5, scale: 2
      add :estimated_net_margin, :decimal, precision: 5, scale: 2
      add :estimated_roi, :decimal, precision: 5, scale: 2

      # ── Category & Classification ───────────────────────────
      add :category, :string
      add :subcategory, :string
      add :product_type, :string
      add :industry, :string
      add :keywords, {:array, :string}
      add :synonyms, {:array, :string}

      # ── Market Data ─────────────────────────────────────────
      # increasing | stable | decreasing
      add :trend_direction, :string
      add :trend_period, :string
      add :seasonality, :string
      add :target_audience, :string
      # low | medium | high
      add :risk_level, :string

      # ── Storage ─────────────────────────────────────────────
      add :storage_type, :string
      add :storage_temp, :string
      add :shelf_life, :string

      # ── Full AI narrative sections (from Worker 15) ─────────
      add :executive_summary, :text
      # {strengths, weaknesses, opportunities, threats}
      add :swot_analysis, :map
      add :business_opportunity, :text
      add :risk_summary, :text
      add :marketing_strategy, :text
      add :launch_strategy, :text
      add :pricing_recommendation, :text

      # ── Complete merged data from all workers ───────────────
      add :full_report_data, :map, default: "{}"

      timestamps(type: :utc_datetime_usec)
    end

    create index(:product_intelligence_reports, [:run_id])
    create index(:product_intelligence_reports, [:product_name])
    create index(:product_intelligence_reports, [:overall_score])
    create index(:product_intelligence_reports, [:recommendation])
  end
end
