defmodule Pip.Catalog.ProductVariant do
  @moduledoc "Product variant schema — size, weight, pack-size variations of a product."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "product_variants" do
    field :sku_suffix, :string
    field :name, :string
    field :barcode, :string
    field :weight_g, :decimal
    field :volume_ml, :decimal
    field :pack_size, :integer
    field :is_active, :boolean, default: true

    belongs_to :product, Pip.Catalog.Product
    belongs_to :unit_of_measure, Pip.Catalog.UnitOfMeasure

    timestamps()
  end

  def changeset(variant, attrs) do
    variant
    |> cast(attrs, [
      :sku_suffix,
      :name,
      :barcode,
      :weight_g,
      :volume_ml,
      :pack_size,
      :is_active,
      :product_id,
      :unit_of_measure_id
    ])
    |> validate_required([:name, :product_id])
    |> validate_number(:weight_g, greater_than: 0)
    |> validate_number(:volume_ml, greater_than: 0)
    |> validate_number(:pack_size, greater_than: 0)
  end
end
