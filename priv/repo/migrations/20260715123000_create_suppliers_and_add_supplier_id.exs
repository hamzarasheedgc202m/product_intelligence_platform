defmodule Pip.Repo.Migrations.CreateSuppliersAndAddSupplierId do
  use Ecto.Migration

  def change do
    create table(:suppliers, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :name, :string
      add :website, :string
      add :phone, :string
      add :address, :string
      add :source_urls, :map
      add :metadata, :map

      timestamps(type: :utc_datetime_usec)
    end

    alter table(:normalized_market_listings) do
      add :supplier_id, references(:suppliers, type: :binary_id, on_delete: :nilify_all)
    end

    create index(:normalized_market_listings, [:supplier_id])
    create index(:suppliers, [:website])
    create index(:suppliers, [:name])
  end
end
