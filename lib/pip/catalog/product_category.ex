defmodule Pip.Catalog.ProductCategory do
  @moduledoc "Product category schema — supports 3-level hierarchy."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "product_categories" do
    field :name, :string
    field :name_ar, :string
    field :slug, :string
    field :description, :string
    field :level, :integer, default: 1
    field :sort_order, :integer, default: 0
    field :is_active, :boolean, default: true

    belongs_to :parent, __MODULE__, foreign_key: :parent_id
    has_many :children, __MODULE__, foreign_key: :parent_id
    has_many :products, Pip.Catalog.Product, foreign_key: :category_id

    timestamps()
  end

  def changeset(category, attrs) do
    category
    |> cast(attrs, [:name, :name_ar, :description, :level, :parent_id, :sort_order, :is_active])
    |> validate_required([:name])
    |> validate_length(:name, min: 2, max: 100)
    |> compute_level()
    |> validate_number(:level, greater_than_or_equal_to: 1, less_than_or_equal_to: 3)
    |> put_slug()
    |> unique_constraint(:slug)
  end

  defp compute_level(changeset) do
    cond do
      # Explicit level passed — respect it
      get_change(changeset, :level) != nil ->
        changeset

      # Has a parent — set to level 2 (context can override to 3 for deeper nesting)
      get_field(changeset, :parent_id) != nil ->
        put_change(changeset, :level, 2)

      # No parent, no explicit level — top-level category
      true ->
        put_change(changeset, :level, 1)
    end
  end

  defp put_slug(changeset) do
    case get_change(changeset, :name) do
      nil -> changeset
      name -> put_change(changeset, :slug, Slug.slugify(name))
    end
  end
end
