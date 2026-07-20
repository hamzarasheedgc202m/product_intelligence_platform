defmodule Pip.Repo.Migrations.CreateProductImages do
  use Ecto.Migration

  def change do
    create table(:product_images, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :url, :string, null: false
      add :thumbnail_url, :string
      add :alt_text, :string
      add :sort_order, :integer, default: 0
      add :is_primary, :boolean, default: false
      add :s3_key, :string, null: false

      add :product_id, references(:products, type: :binary_id, on_delete: :delete_all),
        null: false

      add :uploaded_by_user_id, references(:users, type: :binary_id, on_delete: :nilify_all)
      timestamps(type: :utc_datetime_usec)
    end

    create index(:product_images, [:product_id])
    create index(:product_images, [:is_primary])
  end
end
