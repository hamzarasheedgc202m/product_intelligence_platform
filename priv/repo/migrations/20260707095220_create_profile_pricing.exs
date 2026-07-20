defmodule Pip.Repo.Migrations.CreateProfilePricing do
  use Ecto.Migration

  def change do
    create table(:profile_pricing, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :cogs_per_unit, :decimal
      add :target_selling_price, :decimal
      add :currency, :string
      add :vat_applicable, :boolean, default: false
      add :min_order_qty, :integer
      add :moq_unit, :string
      add :price_validity_days, :integer
      add :incoterms, :string
      add :payment_terms, :string
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_pricing, [:profile_id])
  end
end
