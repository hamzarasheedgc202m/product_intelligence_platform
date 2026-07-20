defmodule Pip.Repo.Migrations.CreateCertifications do
  use Ecto.Migration

  def change do
    create table(:certifications, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :code, :string, null: false
      add :name, :string, null: false
      add :issuing_body, :string
      add :description, :string
      add :is_active, :boolean, default: true
      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:certifications, [:code])
  end
end
