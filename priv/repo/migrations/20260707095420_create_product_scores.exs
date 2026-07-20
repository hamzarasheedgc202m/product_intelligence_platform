defmodule Pip.Repo.Migrations.CreateProductScores do
  use Ecto.Migration

  def change do
    create table(:product_scores, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :market_potential, :integer
      add :financial_viability, :integer
      add :supplier_reliability, :integer
      add :regulatory_compliance, :integer
      add :profit_margin, :integer
      add :demand_confidence, :integer
      add :storage_feasibility, :integer
      add :brand_fit, :integer
      add :risk_level, :integer
      add :time_to_market, :integer
      add :sustainability, :integer
      add :final_score, :integer, null: false
      add :recommendation, :string, null: false
      add :scored_at, :utc_datetime_usec
      add :score_version, :integer, default: 1

      add :product_profile_id,
          references(:product_profiles, type: :binary_id, on_delete: :delete_all), null: false

      add :calculated_by, references(:users, type: :binary_id, on_delete: :nilify_all)

      add :weight_config_id,
          references(:score_weight_configs, type: :binary_id, on_delete: :nilify_all)

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:product_scores, [:product_profile_id])
    create index(:product_scores, [:final_score])
    create index(:product_scores, [:recommendation])
  end
end
