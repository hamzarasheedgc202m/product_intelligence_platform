defmodule Pip.Repo.Migrations.AddAnalysisOrchestratorFields do
  use Ecto.Migration

  def up do
    # Add completion_notes if not exists
    alter table(:product_analysis_runs) do
      modify :completion_notes, :text, null: true
    end

    # Ensure the status column can hold all new states
    # PostgreSQL varchar doesn't need enum changes - just ensure the
    # application validates the statuses (already done in schema)
  end

  def down do
    alter table(:product_analysis_runs) do
      modify :completion_notes, :string, null: true
    end
  end
end
