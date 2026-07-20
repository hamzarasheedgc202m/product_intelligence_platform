defmodule Pip.Repo.Migrations.CreateAnalysisWorkerResults do
  use Ecto.Migration

  def change do
    create table(:analysis_worker_results, primary_key: false) do
      add :id, :binary_id, primary_key: true

      add :run_id, references(:product_analysis_runs, type: :binary_id, on_delete: :delete_all),
        null: false

      # Worker identifier (1-15)
      add :worker_key, :string, null: false
      # e.g. "identify_product", "ecommerce_search", "ai_recommendation"

      add :status, :string, null: false, default: "pending"
      # pending | running | completed | failed

      # JSON payload from the worker
      add :result_data, :map, default: "{}"

      add :error_message, :text

      add :started_at, :utc_datetime_usec
      add :completed_at, :utc_datetime_usec
      add :duration_ms, :integer

      timestamps(type: :utc_datetime_usec)
    end

    create index(:analysis_worker_results, [:run_id])
    create index(:analysis_worker_results, [:worker_key])
    create unique_index(:analysis_worker_results, [:run_id, :worker_key])
  end
end
