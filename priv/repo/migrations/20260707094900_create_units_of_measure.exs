defmodule Pip.Repo.Migrations.CreateUnitsOfMeasure do
  use Ecto.Migration

  def change do
    create table(:units_of_measure, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :symbol, :string, null: false
      add :name, :string, null: false
      add :unit_type, :string, null: false
      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:units_of_measure, [:symbol])
  end
end
