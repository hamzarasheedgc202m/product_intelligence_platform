defmodule Pip.Repo.Migrations.CreateRoles do
  use Ecto.Migration

  def change do
    create table(:roles, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :slug, :string, null: false
      add :name, :string, null: false
      add :description, :string
      add :is_system, :boolean, default: true
      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:roles, [:slug])
  end
end
