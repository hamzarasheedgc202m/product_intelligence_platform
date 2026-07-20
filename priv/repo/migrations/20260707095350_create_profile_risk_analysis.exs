defmodule Pip.Repo.Migrations.CreateProfileRiskAnalysis do
  use Ecto.Migration

  def change do
    create table(:profile_risk_analysis, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :supply_risk_score, :integer
      add :market_risk_score, :integer
      add :regulatory_risk_score, :integer
      add :financial_risk_score, :integer
      add :overall_risk_level, :string
      add :risk_mitigation_plan, :text
      add :risk_notes, :text
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_risk_analysis, [:profile_id])
  end
end
