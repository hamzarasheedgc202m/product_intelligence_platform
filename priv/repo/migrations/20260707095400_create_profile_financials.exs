defmodule Pip.Repo.Migrations.CreateProfileFinancials do
  use Ecto.Migration

  def change do
    create table(:profile_financials, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :projected_monthly_revenue_sar, :decimal
      add :projected_annual_revenue_sar, :decimal
      add :gross_margin_pct, :decimal
      add :net_margin_pct, :decimal
      add :break_even_units, :integer
      add :roi_pct, :decimal
      add :payback_period_months, :integer
      add :financial_assumptions, :text
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_financials, [:profile_id])
  end
end
