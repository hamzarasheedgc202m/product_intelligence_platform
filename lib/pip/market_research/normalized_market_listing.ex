defmodule Pip.MarketResearch.NormalizedMarketListing do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}

  schema "normalized_market_listings" do
    field :product_name, :string
    field :title, :string
    field :url, :string
    field :platform, :string
    field :supplier_id, :binary_id
    field :seller, :string
    field :manufacturer, :string
    field :weight_grams, :integer
    field :package_size, :string
    field :price_cents, :integer
    field :currency, :string
    field :price_per_kg_cents, :integer
    field :availability, :string
    field :rating, :float
    field :reviews_count, :integer
    field :source, :string
    field :fetched_at, :utc_datetime_usec
    field :raw_data, :map

    timestamps(type: :utc_datetime_usec)
  end

  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [
      :product_name,
      :title,
      :url,
      :platform,
      :supplier_id,
      :seller,
      :manufacturer,
      :weight_grams,
      :package_size,
      :price_cents,
      :currency,
      :price_per_kg_cents,
      :availability,
      :rating,
      :reviews_count,
      :source,
      :fetched_at,
      :raw_data
    ])
    |> validate_required([:url, :title])
  end
end
