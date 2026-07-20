defmodule Pip.Repo.Migrations.CreateWorkflowComments do
  use Ecto.Migration

  def change do
    create table(:workflow_comments, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :comment, :text, null: false
      add :decision, :string, default: "comment"

      add :workflow_id, references(:approval_workflows, type: :binary_id, on_delete: :delete_all),
        null: false

      add :stage_id, references(:workflow_stages, type: :binary_id, on_delete: :delete_all)
      add :user_id, references(:users, type: :binary_id, on_delete: :nilify_all), null: false
      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create index(:workflow_comments, [:workflow_id])
    create index(:workflow_comments, [:stage_id])
  end
end
