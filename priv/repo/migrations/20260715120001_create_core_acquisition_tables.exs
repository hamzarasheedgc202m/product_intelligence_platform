defmodule Pip.Repo.Migrations.CreateCoreAcquisitionTables do
  use Ecto.Migration

  def change do
    create table(:connectors, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :name, :string, null: false
      add :connector_type, :string, null: false
      add :config, :map, null: false
      add :auth, :map
      add :schedule, :map
      add :rate_limits, :map
      add :health, :string, default: "unknown"
      add :trust_score, :float, default: 0.0
      add :data_quality_score, :float, default: 0.0
      add :last_sync_at, :utc_datetime
      add :last_sync_duration_ms, :integer
      add :error_history, :map, default: %{}
      add :priority, :integer, default: 100
      timestamps()
    end

    create table(:api_providers, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :name, :string, null: false
      add :version, :string
      add :auth_type, :string
      add :rate_limits, :map
      add :daily_limit, :integer
      add :monthly_limit, :integer
      add :cost_per_month, :decimal
      add :status, :string, default: "active"
      add :owner, :string
      add :support_contact, :string
      add :documentation_url, :string
      add :production_url, :string
      add :sandbox_url, :string
      timestamps()
    end

    create table(:acquisition_products, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :sku, :string
      add :barcode, :string
      add :name, :string
      add :brand, :string
      add :category, :string
      add :subcategory, :string
      add :description, :text
      add :attributes, :map
      add :confidence_score, :float, default: 0.0
      add :source_count, :integer, default: 0
      add :inserted_at, :utc_datetime
      add :updated_at, :utc_datetime
    end

    create table(:product_sources, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :product_id, references(:acquisition_products, type: :uuid, on_delete: :delete_all)
      add :connector_id, references(:connectors, type: :uuid, on_delete: :nilify_all)
      add :source_url, :text
      add :payload, :map
      add :collected_at, :utc_datetime
      timestamps()
    end

    create table(:validation_results, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :product_source_id, references(:product_sources, type: :uuid, on_delete: :delete_all)
      add :rules, :map
      add :status, :string
      add :errors, :map
      add :confidence, :float, default: 0.0
      timestamps()
    end

    create table(:acquisition_jobs, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :connector_id, references(:connectors, type: :uuid, on_delete: :nilify_all)
      add :status, :string
      add :attempts, :integer, default: 0
      add :started_at, :utc_datetime
      add :finished_at, :utc_datetime
      add :meta, :map
      timestamps()
    end

    create index(:connectors, [:name])
    create index(:acquisition_products, [:sku])
    create index(:acquisition_products, [:barcode])
    create index(:product_sources, [:product_id])
    create index(:acquisition_jobs, [:connector_id])
  end
end
