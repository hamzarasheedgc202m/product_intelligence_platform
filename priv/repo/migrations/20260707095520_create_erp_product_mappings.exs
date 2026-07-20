defmodule Pip.Repo.Migrations.CreateErpProductMappings do
  use Ecto.Migration

  def change do
    create table(:erp_product_mappings, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :erp_item_code, :string, null: false
      add :erp_item_name, :string
      add :last_synced_at, :utc_datetime_usec
      add :sync_count, :integer, default: 1

      add :product_id, references(:products, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:erp_product_mappings, [:product_id])
    create unique_index(:erp_product_mappings, [:erp_item_code])
  end
end
