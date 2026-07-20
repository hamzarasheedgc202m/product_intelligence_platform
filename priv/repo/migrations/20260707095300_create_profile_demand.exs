defmodule Pip.Repo.Migrations.CreateProfileDemand do
  use Ecto.Migration

  def change do
    create table(:profile_demand, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :monthly_forecast_units, :integer
      add :seasonality_pattern, :string
      add :peak_season_months, {:array, :string}, default: []
      add :demand_trend, :string
      add :market_size_sar, :decimal
      add :demand_drivers, :text
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_demand, [:profile_id])
  end
end
