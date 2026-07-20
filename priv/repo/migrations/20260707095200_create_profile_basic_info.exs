defmodule Pip.Repo.Migrations.CreateProfileBasicInfo do
  use Ecto.Migration

  def change do
    create table(:profile_basic_info, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :product_full_name, :string
      add :product_description, :text
      add :product_category, :string
      add :product_subcategory, :string
      add :target_market, :string
      add :unique_selling_points, {:array, :string}, default: []
      add :origin_country, :string
      add :manufacturer_name, :string
      add :manufacturer_website, :string
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_basic_info, [:profile_id])
  end
end
