defmodule Pip.Repo.Migrations.CreateRawSearchResultsAndNormalizedListings do
  use Ecto.Migration

  def change do
    create_if_not_exists table(:raw_search_results, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :run_id, :binary_id
      add :query, :string, null: false
      add :provider, :string, null: false
      add :result_count, :integer, default: 0
      add :results, :map, default: "{}"
      add :fetched_at, :utc_datetime_usec

      timestamps(type: :utc_datetime_usec)
    end

    create_if_not_exists table(:normalized_market_listings, primary_key: false) do
      add :id, :binary_id, primary_key: true
      add :product_name, :string
      add :title, :string, null: false
      add :url, :text, null: false
      add :platform, :string
      add :seller, :string
      add :manufacturer, :string
      add :weight_grams, :integer
      add :package_size, :string
      add :price_cents, :integer
      add :currency, :string, default: "PKR"
      add :price_per_kg_cents, :integer
      add :availability, :string
      add :rating, :float
      add :reviews_count, :integer
      add :source, :string
      add :fetched_at, :utc_datetime_usec
      add :raw_data, :map, default: "{}"

      timestamps(type: :utc_datetime_usec)
    end

    create_if_not_exists index(:raw_search_results, [:run_id])
    create_if_not_exists index(:raw_search_results, [:query])
    create_if_not_exists index(:normalized_market_listings, [:product_name])
    create_if_not_exists index(:normalized_market_listings, [:platform])
    create_if_not_exists unique_index(:normalized_market_listings, [:url])
  end
end
