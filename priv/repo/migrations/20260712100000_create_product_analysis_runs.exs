defmodule Pip.Repo.Migrations.CreateProductAnalysisRuns do
  use Ecto.Migration

  def change do
    create table(:product_analysis_runs, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :product_name, :string, null: false
      add :product_id, references(:products, type: :binary_id, on_delete: :nilify_all)
      add :triggered_by, references(:users, type: :binary_id, on_delete: :nilify_all)

      add :status, :string, null: false, default: "pending"
      # pending | running | completed | failed

      add :total_workers, :integer, null: false, default: 15
      add :completed_workers, :integer, null: false, default: 0
      add :failed_workers, :integer, null: false, default: 0

      add :version, :integer, null: false, default: 1
      # increments on re-analysis of same product

      add :started_at, :utc_datetime_usec
      add :completed_at, :utc_datetime_usec

      add :error_message, :text

      # Merged final data from all workers (for quick reads)
      add :analysis_data, :map, default: "{}"

      timestamps(type: :utc_datetime_usec)
    end

    create index(:product_analysis_runs, [:product_name])
    create index(:product_analysis_runs, [:product_id])
    create index(:product_analysis_runs, [:status])
    create index(:product_analysis_runs, [:triggered_by])
    create index(:product_analysis_runs, [:inserted_at])
  end
end
