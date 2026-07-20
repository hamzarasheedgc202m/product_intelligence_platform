defmodule Pip.Repo.Migrations.CreateErpSyncJobs do
  use Ecto.Migration

  def change do
    create table(:erp_sync_jobs, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :status, :string, default: "pending"
      add :erp_item_code, :string
      add :payload_sent, :map
      add :response_received, :map
      add :error_message, :text
      add :attempt_number, :integer, default: 1
      add :started_at, :utc_datetime_usec
      add :completed_at, :utc_datetime_usec
      add :product_id, references(:products, type: :binary_id, on_delete: :restrict), null: false
      add :triggered_by, references(:users, type: :binary_id, on_delete: :nilify_all)
      timestamps(type: :utc_datetime_usec)
    end

    create index(:erp_sync_jobs, [:product_id])
    create index(:erp_sync_jobs, [:status])
  end
end
