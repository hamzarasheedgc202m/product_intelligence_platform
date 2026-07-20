defmodule Pip.Catalog.Tag do
  @moduledoc "Product tag schema — free-form labels for filtering and grouping."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "tags" do
    field :name, :string
    field :slug, :string
    field :color, :string, default: "#6366f1"

    many_to_many :products, Pip.Catalog.Product, join_through: "product_tags"

    timestamps()
  end

  def changeset(tag, attrs) do
    tag
    |> cast(attrs, [:name, :color])
    |> validate_required([:name])
    |> validate_length(:name, min: 1, max: 50)
    |> then(fn cs -> put_change(cs, :slug, Slug.slugify(get_change(cs, :name) || "")) end)
    |> unique_constraint(:slug)
  end
end
