defmodule Pip.Repo.Migrations.CreateProductProfiles do
  use Ecto.Migration

  def change do
    create table(:product_profiles, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :completion_percentage, :integer, default: 0, null: false
      add :version_number, :integer, default: 1, null: false
      add :notes, :text
      add :last_saved_at, :utc_datetime_usec

      add :product_id, references(:products, type: :binary_id, on_delete: :delete_all),
        null: false

      add :created_by, references(:users, type: :binary_id, on_delete: :nilify_all)
      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:product_profiles, [:product_id])
  end
end
