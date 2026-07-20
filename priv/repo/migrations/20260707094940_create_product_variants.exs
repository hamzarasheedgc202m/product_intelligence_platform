defmodule Pip.Repo.Migrations.CreateProductVariants do
  use Ecto.Migration

  def change do
    create table(:product_variants, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :sku_suffix, :string
      add :name, :string, null: false
      add :barcode, :string
      add :weight_g, :decimal
      add :volume_ml, :decimal
      add :pack_size, :integer
      add :is_active, :boolean, default: true

      add :product_id, references(:products, type: :binary_id, on_delete: :delete_all),
        null: false

      add :unit_of_measure_id,
          references(:units_of_measure, type: :binary_id, on_delete: :nilify_all)

      timestamps(type: :utc_datetime_usec)
    end

    create index(:product_variants, [:product_id])
  end
end
