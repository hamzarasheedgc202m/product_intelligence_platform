defmodule Pip.Repo.Migrations.CreateWorkflowStages do
  use Ecto.Migration

  def change do
    create table(:workflow_stages, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :stage_number, :integer, null: false
      add :required_role, :string, null: false
      add :status, :string, default: "waiting"
      add :decided_at, :utc_datetime_usec

      add :workflow_id, references(:approval_workflows, type: :binary_id, on_delete: :delete_all),
        null: false

      add :decided_by, references(:users, type: :binary_id, on_delete: :nilify_all)
      timestamps(type: :utc_datetime_usec)
    end

    create index(:workflow_stages, [:workflow_id])
    create unique_index(:workflow_stages, [:workflow_id, :stage_number])
  end
end
