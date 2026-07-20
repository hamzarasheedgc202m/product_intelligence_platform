defmodule Pip.Repo.Migrations.CreateScoreWeightConfigs do
  use Ecto.Migration

  def change do
    create table(:score_weight_configs, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :description, :text
      add :is_active, :boolean, default: false
      add :market_potential, :decimal, null: false
      add :financial_viability, :decimal, null: false
      add :supplier_reliability, :decimal, null: false
      add :regulatory_compliance, :decimal, null: false
      add :profit_margin, :decimal, null: false
      add :demand_confidence, :decimal, null: false
      add :storage_feasibility, :decimal, null: false
      add :brand_fit, :decimal, null: false
      add :risk_level, :decimal, null: false
      add :time_to_market, :decimal, null: false
      add :sustainability, :decimal, null: false
      add :created_by, references(:users, type: :binary_id, on_delete: :nilify_all)
      timestamps(type: :utc_datetime_usec)
    end

    create index(:score_weight_configs, [:is_active])
  end
end
