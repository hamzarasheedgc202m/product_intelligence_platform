defmodule Pip.Acquisition.Schemas.Product do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "acquisition_products" do
    field :sku, :string
    field :barcode, :string
    field :name, :string
    field :brand, :string
    field :category, :string
    field :subcategory, :string
    field :description, :string
    field :attributes, :map
    field :confidence_score, :float
    field :source_count, :integer, default: 0
    timestamps()
  end

  def changeset(product, attrs) do
    product
    |> cast(attrs, [
      :sku,
      :barcode,
      :name,
      :brand,
      :category,
      :subcategory,
      :description,
      :attributes,
      :confidence_score,
      :source_count
    ])
  end
end
