defmodule Pip.Repo.Migrations.CreateProfileQuality do
  use Ecto.Migration

  def change do
    create table(:profile_quality, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :quality_standards, {:array, :string}, default: []
      add :certifications_held, {:array, :string}, default: []
      add :shelf_life_days, :integer
      add :quality_grade, :string
      add :testing_requirements, :text
      add :defect_tolerance_pct, :decimal
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_quality, [:profile_id])
  end
end
