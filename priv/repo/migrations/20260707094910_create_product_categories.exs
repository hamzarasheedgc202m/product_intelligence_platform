defmodule Pip.Repo.Migrations.CreateProductCategories do
  use Ecto.Migration

  def change do
    create table(:product_categories, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string, null: false
      add :name_ar, :string
      add :slug, :string, null: false
      add :description, :string
      add :level, :integer, default: 1
      add :sort_order, :integer, default: 0
      add :is_active, :boolean, default: true
      add :parent_id, references(:product_categories, type: :binary_id, on_delete: :nilify_all)
      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:product_categories, [:slug])
    create index(:product_categories, [:parent_id])
    create index(:product_categories, [:level])
  end
end
