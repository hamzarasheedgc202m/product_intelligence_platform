defmodule Pip.Repo.Migrations.AddMarketSizePkrToProfileDemand do
  use Ecto.Migration

  def change do
    alter table(:profile_demand) do
      add :market_size_pkr, :decimal, precision: 18, scale: 2
      add :search_volume_monthly, :integer
      add :need_category, :string
    end
  end
end
