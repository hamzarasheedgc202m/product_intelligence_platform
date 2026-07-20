defmodule Pip.Repo.Migrations.CreateCountries do
  use Ecto.Migration

  def change do
    create table(:countries, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :code, :string, null: false, size: 2
      add :name, :string, null: false
      add :name_ar, :string
      add :region, :string
      add :is_active, :boolean, default: true
      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:countries, [:code])
  end
end
