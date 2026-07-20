defmodule Pip.Repo.Migrations.CreateProfileCompliance do
  use Ecto.Migration

  def change do
    create table(:profile_compliance, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :regulatory_approvals, {:array, :string}, default: []
      add :restricted_ingredients, :text
      add :halal_status, :string
      add :country_restrictions, {:array, :string}, default: []
      add :import_license_required, :boolean, default: false
      add :compliance_notes, :text
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_compliance, [:profile_id])
  end
end
