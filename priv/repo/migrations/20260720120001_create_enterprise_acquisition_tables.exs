defmodule Pip.Repo.Migrations.CreateEnterpriseAcquisitionTables do
  use Ecto.Migration

  def change do
    # ── Research Jobs ────────────────────────────────────────────────────
    create table(:research_jobs, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :title, :string, null: false
      add :description, :text
      add :job_type, :string, null: false, default: "acquisition"
      add :status, :string, null: false, default: "pending"
      add :priority, :integer, default: 50
      add :progress, :float, default: 0.0
      add :total_items, :integer, default: 0
      add :processed_items, :integer, default: 0
      add :failed_items, :integer, default: 0
      add :connector_ids, {:array, :uuid}, default: []
      add :params, :map, default: %{}
      add :result, :map
      add :error, :text
      add :started_at, :utc_datetime
      add :completed_at, :utc_datetime
      add :scheduled_at, :utc_datetime
      add :created_by_user_id, references(:users, type: :uuid, on_delete: :nilify_all)
      timestamps()
    end

    # ── Normalized Products (universal schema) ───────────────────────────
    create table(:normalized_products, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :product_id, references(:products, type: :uuid, on_delete: :delete_all)
      add :source_product_id, references(:products, type: :uuid, on_delete: :delete_all)
      add :connector_id, references(:connectors, type: :uuid, on_delete: :nilify_all)
      add :research_job_id, references(:research_jobs, type: :uuid, on_delete: :nilify_all)

      # Universal schema fields
      add :product_name, :string, null: false
      add :brand, :string
      add :category, :string
      add :subcategory, :string
      add :sku, :string
      add :barcode, :string
      add :price, :decimal
      add :currency, :string, default: "PKR"
      add :stock_status, :string
      add :country_of_origin, :string
      add :supplier_name, :string
      add :supplier_url, :text
      add :image_url, :text
      add :description, :text
      add :ingredients, :text
      add :nutrition_facts, :map
      add :certifications, {:array, :string}, default: []
      add :warranty_info, :text
      add :tags, {:array, :string}, default: []
      add :source_url, :text
      add :source_type, :string
      add :collected_at, :utc_datetime
      add :confidence_score, :float, default: 0.0
      add :validation_status, :string, default: "pending"
      add :normalization_status, :string, default: "pending"
      add :raw_data, :map
      timestamps()
    end

    # ── Manual Uploads ───────────────────────────────────────────────────
    create table(:manual_uploads, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :upload_type, :string, null: false
      add :file_name, :string, null: false
      add :file_path, :text, null: false
      add :file_size, :integer
      add :content_type, :string
      add :status, :string, default: "uploaded"
      add :processing_result, :map
      add :extracted_data, :map
      add :error, :text
      add :notes, :text
      add :research_job_id, references(:research_jobs, type: :uuid, on_delete: :nilify_all)
      add :uploaded_by_user_id, references(:users, type: :uuid, on_delete: :nilify_all)
      timestamps()
    end

    # ── API Usage Logs ───────────────────────────────────────────────────
    create table(:api_usage_logs, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :api_provider_id, references(:api_providers, type: :uuid, on_delete: :delete_all)
      add :connector_id, references(:connectors, type: :uuid, on_delete: :nilify_all)
      add :endpoint, :string
      add :method, :string
      add :status_code, :integer
      add :response_time_ms, :integer
      add :request_size_bytes, :integer
      add :response_size_bytes, :integer
      add :cost, :decimal, default: 0
      add :error_message, :text
      add :metadata, :map, default: %{}
      add :used_at, :utc_datetime, null: false
      timestamps()
    end

    # ── Connector Health Logs ────────────────────────────────────────────
    create table(:connector_health_logs, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :connector_id, references(:connectors, type: :uuid, on_delete: :delete_all)
      add :status, :string, null: false
      add :response_time_ms, :integer
      add :error_message, :text
      add :check_type, :string, default: "health_check"
      add :metadata, :map, default: %{}
      add :checked_at, :utc_datetime, null: false
      timestamps()
    end

    # ── Error Logs ───────────────────────────────────────────────────────
    create table(:error_logs, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :source, :string, null: false
      add :source_id, :uuid
      add :error_type, :string, null: false
      add :error_message, :text, null: false
      add :stacktrace, :text
      add :context, :map, default: %{}
      add :severity, :string, default: "error"
      add :resolved, :boolean, default: false
      add :resolved_at, :utc_datetime
      add :resolved_by_user_id, references(:users, type: :uuid, on_delete: :nilify_all)
      timestamps()
    end

    # ── API Quotas (per connector per day) ───────────────────────────────
    create table(:api_quotas, primary_key: false) do
      add :id, :uuid, primary_key: true
      add :api_provider_id, references(:api_providers, type: :uuid, on_delete: :delete_all)
      add :connector_id, references(:connectors, type: :uuid, on_delete: :delete_all)
      add :period, :string, null: false, default: "daily"
      add :limit_value, :integer, null: false
      add :used_value, :integer, default: 0
      add :period_start, :utc_datetime, null: false
      add :period_end, :utc_datetime, null: false
      add :is_exceeded, :boolean, default: false
      timestamps()
    end

    # ── Indexes ──────────────────────────────────────────────────────────
    create index(:research_jobs, [:status])
    create index(:research_jobs, [:job_type])
    create index(:research_jobs, [:priority])
    create index(:research_jobs, [:scheduled_at])
    create index(:research_jobs, [:created_by_user_id])

    create index(:normalized_products, [:product_id])
    create index(:normalized_products, [:connector_id])
    create index(:normalized_products, [:research_job_id])
    create index(:normalized_products, [:validation_status])
    create index(:normalized_products, [:normalization_status])
    create index(:normalized_products, [:category])
    create index(:normalized_products, [:brand])
    create unique_index(:normalized_products, [:sku, :connector_id], where: "sku IS NOT NULL")

    create unique_index(:normalized_products, [:barcode, :connector_id],
             where: "barcode IS NOT NULL"
           )

    create index(:manual_uploads, [:status])
    create index(:manual_uploads, [:upload_type])
    create index(:manual_uploads, [:uploaded_by_user_id])

    create index(:api_usage_logs, [:api_provider_id])
    create index(:api_usage_logs, [:connector_id])
    create index(:api_usage_logs, [:used_at])
    create index(:api_usage_logs, [:status_code])

    create index(:connector_health_logs, [:connector_id])
    create index(:connector_health_logs, [:checked_at])
    create index(:connector_health_logs, [:status])

    create index(:error_logs, [:source])
    create index(:error_logs, [:error_type])
    create index(:error_logs, [:severity])
    create index(:error_logs, [:resolved])
    create index(:error_logs, [:inserted_at])

    create index(:api_quotas, [:api_provider_id])
    create index(:api_quotas, [:connector_id])
    create index(:api_quotas, [:period])
    create unique_index(:api_quotas, [:api_provider_id, :connector_id, :period, :period_start])
  end
end
