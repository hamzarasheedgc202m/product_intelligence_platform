defmodule Pip.Repo.Migrations.CreateProfileBrandMarketing do
  use Ecto.Migration

  def change do
    create table(:profile_brand_marketing, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :brand_positioning, :text
      add :marketing_channels, {:array, :string}, default: []
      add :digital_presence, :map
      add :packaging_design_ready, :boolean, default: false
      add :influencer_strategy, :text
      add :promotional_budget_sar, :decimal
      add :launch_strategy, :text
      add :saved_by, :binary_id
      add :notes, :text

      add :profile_id, references(:product_profiles, type: :binary_id, on_delete: :delete_all),
        null: false

      timestamps(type: :utc_datetime_usec)
    end

    create unique_index(:profile_brand_marketing, [:profile_id])
  end
end
