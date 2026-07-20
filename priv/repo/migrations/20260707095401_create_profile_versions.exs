defmodule Pip.Repo.Migrations.CreateProfileVersions do
  use Ecto.Migration

  def change do
    create table(:profile_versions, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :version_number, :integer, null: false
      add :snapshot, :map, null: false
      add :reason, :string

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      add :created_by, references(:users, type: :binary_id, on_delete: :nilify_all)
      timestamps(type: :utc_datetime_usec, updated_at: false)
    end

    create index(:profile_versions, [:profile_id])
  end
end
