defmodule Pip.Catalog.ProductImage do
  @moduledoc "Product image schema — S3-backed image references."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "product_images" do
    field :url, :string
    field :thumbnail_url, :string
    field :alt_text, :string
    field :sort_order, :integer, default: 0
    field :is_primary, :boolean, default: false
    field :s3_key, :string

    belongs_to :product, Pip.Catalog.Product
    belongs_to :uploaded_by, Pip.Accounts.User, foreign_key: :uploaded_by_user_id

    timestamps()
  end

  def changeset(image, attrs) do
    image
    |> cast(attrs, [
      :url,
      :thumbnail_url,
      :alt_text,
      :sort_order,
      :is_primary,
      :s3_key,
      :product_id,
      :uploaded_by_user_id
    ])
    |> validate_required([:url, :s3_key, :product_id])
    |> validate_format(:url, ~r/^https?:\/\//, message: "must be a valid URL")
  end
end
