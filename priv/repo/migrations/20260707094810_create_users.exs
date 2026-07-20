defmodule Pip.Repo.Migrations.CreateUsers do
  use Ecto.Migration

  def change do
    create table(:users, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :email, :string, null: false
      add :full_name, :string, null: false
      add :phone, :string
      add :avatar_url, :string
      add :hashed_password, :string, null: false
      add :status, :string, default: "active"
      add :is_active, :boolean, default: true
      add :last_login_at, :utc_datetime_usec
      add :deactivated_at, :utc_datetime_usec
      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:users, [:email])
    create index(:users, [:status])
    create index(:users, [:is_active])
  end
end
