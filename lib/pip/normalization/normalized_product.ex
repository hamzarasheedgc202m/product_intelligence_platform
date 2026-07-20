defmodule Pip.Acquisition.Schemas.NormalizedProduct do
  @moduledoc "Universal product schema — every source normalizes into this shape."
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @validation_statuses ~w(pending passed failed review)a
  @normalization_statuses ~w(pending completed failed)a

  schema "normalized_products" do
    field :product_name, :string
    field :brand, :string
    field :category, :string
    field :subcategory, :string
    field :sku, :string
    field :barcode, :string
    field :price, :decimal
    field :currency, :string, default: "PKR"
    field :stock_status, :string
    field :country_of_origin, :string
    field :supplier_name, :string
    field :supplier_url, :string
    field :image_url, :string
    field :description, :string
    field :ingredients, :string
    field :nutrition_facts, :map
    field :certifications, {:array, :string}, default: []
    field :warranty_info, :string
    field :tags, {:array, :string}, default: []
    field :source_url, :string
    field :source_type, :string
    field :collected_at, :utc_datetime
    field :confidence_score, :float, default: 0.0
    field :validation_status, Ecto.Enum, values: @validation_statuses, default: :pending
    field :normalization_status, Ecto.Enum, values: @normalization_statuses, default: :pending
    field :raw_data, :map

    belongs_to :product, Pip.Catalog.Product, foreign_key: :product_id
    belongs_to :source_product, Pip.Acquisition.Schemas.Product, foreign_key: :source_product_id
    belongs_to :connector, Pip.Acquisition.Schemas.Connector, foreign_key: :connector_id
    belongs_to :research_job, Pip.Acquisition.Schemas.ResearchJob, foreign_key: :research_job_id

    timestamps()
  end

  def changeset(np, attrs) do
    np
    |> cast(attrs, [
      :product_name,
      :brand,
      :category,
      :subcategory,
      :sku,
      :barcode,
      :price,
      :currency,
      :stock_status,
      :country_of_origin,
      :supplier_name,
      :supplier_url,
      :image_url,
      :description,
      :ingredients,
      :nutrition_facts,
      :certifications,
      :warranty_info,
      :tags,
      :source_url,
      :source_type,
      :collected_at,
      :confidence_score,
      :validation_status,
      :normalization_status,
      :raw_data,
      :product_id,
      :source_product_id,
      :connector_id,
      :research_job_id
    ])
    |> validate_required([:product_name])
    |> validate_number(:confidence_score, greater_than_or_equal_to: 0, less_than_or_equal_to: 1)
    |> validate_number(:price, greater_than_or_equal_to: 0)
  end

  def validation_status_options, do: @validation_statuses
  def normalization_status_options, do: @normalization_statuses
end
