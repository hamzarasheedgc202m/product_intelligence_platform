defmodule Pip.Repo.Migrations.CreateProfilePackaging do
  use Ecto.Migration

  def change do
    create table(:profile_packaging, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :primary_packaging_type, :string
      add :secondary_packaging_type, :string
      add :units_per_carton, :integer
      add :carton_weight_kg, :decimal
      add :carton_dimensions_cm, :map
      add :barcode_type, :string
      add :labelling_requirements, :text
      add :recyclable, :boolean, default: false
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_packaging, [:profile_id])
  end
end
