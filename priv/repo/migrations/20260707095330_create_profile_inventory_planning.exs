defmodule Pip.Repo.Migrations.CreateProfileInventoryPlanning do
  use Ecto.Migration

  def change do
    create table(:profile_inventory_planning, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :reorder_point_units, :integer
      add :safety_stock_days, :integer
      add :min_stock_level, :integer
      add :max_stock_level, :integer
      add :abc_classification, :string
      add :slow_moving_risk, :string
      add :inventory_notes, :text
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_inventory_planning, [:profile_id])
  end
end
