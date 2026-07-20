defmodule Pip.Repo.Migrations.AddCanonicalSupplierId do
  use Ecto.Migration

  def change do
    alter table(:suppliers) do
      add :canonical_supplier_id, references(:suppliers, type: :binary_id, on_delete: :nilify_all)
    end

    create index(:suppliers, [:canonical_supplier_id])
  end
end
