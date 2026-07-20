defmodule Pip.Repo.Migrations.CreateProfileProcurement do
  use Ecto.Migration

  def change do
    create table(:profile_procurement, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :lead_time_days, :integer
      add :production_capacity_monthly, :integer
      add :preferred_supplier_id, :binary_id
      add :alternative_suppliers, {:array, :string}, default: []
      add :procurement_risk_level, :string
      add :import_export_restrictions, :text
      add :custom_duty_pct, :decimal
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_procurement, [:profile_id])
  end
end
