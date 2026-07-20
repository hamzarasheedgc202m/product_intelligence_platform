defmodule Pip.Repo.Migrations.CreateProducts do
  use Ecto.Migration

  def change do
    create table(:products, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :sku, :string
      add :slug, :string
      add :name, :string, null: false
      add :name_ar, :string
      add :brand, :string
      add :barcode, :string
      add :description, :text
      add :description_ar, :text
      add :status, :string, null: false, default: "draft"
      add :product_type, :string, null: false, default: "physical"
      add :origin_country, :string
      add :launch_date, :date
      add :archived_at, :utc_datetime_usec
      add :erp_item_code, :string
      add :erp_synced_at, :utc_datetime_usec
      add :category_id, references(:product_categories, type: :binary_id, on_delete: :restrict)
      add :created_by, references(:users, type: :binary_id, on_delete: :nilify_all)
      add :assigned_to, references(:users, type: :binary_id, on_delete: :nilify_all)
      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:products, [:sku], where: "sku IS NOT NULL")
    create unique_index(:products, [:slug], where: "slug IS NOT NULL")
    create index(:products, [:status])
    create index(:products, [:category_id])
    create index(:products, [:assigned_to])
    create index(:products, [:brand])
    create index(:products, [:inserted_at])
  end
end
