defmodule Pip.Repo.Migrations.CreateApprovalWorkflows do
  use Ecto.Migration

  def change do
    create table(:approval_workflows, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :status, :string, null: false, default: "pending"
      add :current_stage, :integer, default: 1, null: false
      add :completed_at, :utc_datetime_usec
      add :product_id, references(:products, type: :binary_id, on_delete: :restrict), null: false
      add :product_score_id, references(:product_scores, type: :binary_id, on_delete: :nilify_all)
      add :initiated_by, references(:users, type: :binary_id, on_delete: :nilify_all)
      timestamps(type: :utc_datetime_usec)
    end

    create index(:approval_workflows, [:product_id])
    create index(:approval_workflows, [:status])
    create index(:approval_workflows, [:current_stage])
  end
end
