defmodule Pip.Repo.Migrations.CreateProductTags do
  use Ecto.Migration

  def change do
    create table(:product_tags, primary_key: false) do
      add :product_id, references(:products, type: :binary_id, on_delete: :delete_all),
        null: false

      add :tag_id, references(:tags, type: :binary_id, on_delete: :delete_all), null: false
    end

    create unique_index(:product_tags, [:product_id, :tag_id])
  end
end
