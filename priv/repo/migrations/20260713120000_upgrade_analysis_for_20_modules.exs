defmodule Pip.Repo.Migrations.UpgradeAnalysisFor20Modules do
  use Ecto.Migration

  def change do
    # Add new columns to worker results
    alter table(:analysis_worker_results) do
      add_if_not_exists :confidence_score, :integer, default: nil
      add_if_not_exists :failure_reason, :text, default: nil
      add_if_not_exists :retry_count, :integer, default: 0
      add_if_not_exists :status_detail, :string, default: nil
      add_if_not_exists :data_sources, {:array, :text}, default: []
      add_if_not_exists :module_number, :integer, default: nil
    end

    # Update status enum to support new statuses (stored as string, just update constraint)
    # statuses: pending | running | completed | failed | partial | skipped | retrying

    # Update default total_workers to 20
    execute(
      "ALTER TABLE product_analysis_runs ALTER COLUMN total_workers SET DEFAULT 20",
      "ALTER TABLE product_analysis_runs ALTER COLUMN total_workers SET DEFAULT 15"
    )

    # Add analysis_summary column to runs for partial completion notes
    alter table(:product_analysis_runs) do
      add_if_not_exists :completion_notes, :text, default: nil
      add_if_not_exists :modules_completed, :integer, default: 0
      add_if_not_exists :modules_failed, :integer, default: 0
    end
  end
end
