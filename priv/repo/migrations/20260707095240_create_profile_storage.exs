defmodule Pip.Repo.Migrations.CreateProfileStorage do
  use Ecto.Migration

  def change do
    create table(:profile_storage, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :storage_temp_min_c, :decimal
      add :storage_temp_max_c, :decimal
      add :humidity_pct_max, :decimal
      add :requires_cold_chain, :boolean, default: false
      add :storage_conditions, :text
      add :special_handling, :text
      add :warehouse_class, :string
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_storage, [:profile_id])
  end
end
