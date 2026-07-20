defmodule Pip.Repo.Migrations.AddMarketIntelligenceSnapshots do
  use Ecto.Migration

  def change do
    create table(:market_intelligence_snapshots, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :run_id, references(:product_analysis_runs, type: :binary_id, on_delete: :delete_all),
        null: false

      add :product_name, :string, null: false
      add :score_overall, :integer
      add :score_demand, :integer
      add :score_competition, :integer
      add :score_supplier, :integer
      add :score_availability, :integer
      add :score_trend, :integer
      add :confidence_score, :integer
      add :recommendation, :string
      add :snapshot_data, :map, default: %{}

      timestamps(type: :utc_datetime_usec)
    end

    create table(:supplier_results, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :run_id, references(:product_analysis_runs, type: :binary_id, on_delete: :delete_all),
        null: false

      add :company_name, :string
      add :company_type, :string
      add :location, :string
      add :source_url, :string
      add :signals, :map, default: %{}

      timestamps(type: :utc_datetime_usec)
    end

    create table(:competitor_results, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :run_id, references(:product_analysis_runs, type: :binary_id, on_delete: :delete_all),
        null: false

      add :competitor_name, :string
      add :positioning, :string
      add :market_share, :string
      add :signals, :map, default: %{}

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:market_intelligence_snapshots, [:run_id])
  end
end
