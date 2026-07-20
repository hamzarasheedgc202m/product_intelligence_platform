defmodule Pip.Catalog do
  @moduledoc """
  The Catalog context.

  Manages the product master: products, categories, variants, images,
  units of measure, certifications, countries, and tags.

  This is the single public API for all catalog operations.
  The Catalog context does NOT handle research or profiling —
  those belong to the ProductResearch context.

  ## Product Lifecycle (status transitions)
  `:draft` → `:under_research` → `:profiling` → `:scoring` → `:pending_approval`
  → `:approved` → `:erp_synced`
  `:rejected` (from any approval stage)
  `:on_hold` (paused)
  `:archived` (soft-removed)
  """

  import Ecto.Query, warn: false

  alias Pip.Repo
  alias Pip.Catalog.{Product, ProductCategory}
  alias Pip.Catalog.{UnitOfMeasure, Certification, Country, Tag}
  alias Pip.Catalog.Queries.{ProductQueries, CategoryQueries}

  # ── Products ────────────────────────────────────────────────────────────

  @doc "Returns paginated products with optional filters."
  def list_products(params \\ %{}) do
    ProductQueries.base_query()
    |> ProductQueries.apply_filters(params)
    |> ProductQueries.apply_sort(params)
    |> Repo.all()
  end

  @doc "Gets a single product by ID. Raises if not found."
  def get_product!(id), do: Repo.get!(Product, id)

  @doc "Gets a single product by slug."
  def get_product_by_slug(slug), do: Repo.get_by(Product, slug: slug)

  @doc "Creates a product in draft status. Accepts attrs map (must include created_by)."
  def create_product(attrs) do
    %Product{}
    |> Product.creation_changeset(attrs)
    |> Repo.insert()
    |> broadcast_change(:product_created)
  end

  @doc "Creates a product in draft status with explicit user."
  def create_product(attrs, %Pip.Accounts.User{} = user) do
    %Product{}
    |> Product.creation_changeset(attrs)
    |> Ecto.Changeset.put_change(:created_by, user.id)
    |> Repo.insert()
    |> broadcast_change(:product_created)
  end

  @doc "Updates a product."
  def update_product(%Product{} = product, attrs) do
    product
    |> Product.update_changeset(attrs)
    |> Repo.update()
    |> broadcast_change(:product_updated)
  end

  @doc "Deletes a product (hard delete — use archive_product for soft delete)."
  def delete_product(%Product{} = product) do
    Repo.delete(product)
  end

  @doc "Transitions product status."
  def transition_status(%Product{} = product, new_status) do
    product
    |> Product.status_changeset(%{status: new_status})
    |> Repo.update()
    |> broadcast_change(:product_status_changed)
  end

  @doc "Soft-archives a product."
  def archive_product(%Product{} = product) do
    product
    |> Ecto.Changeset.change(status: :archived, archived_at: DateTime.utc_now())
    |> Repo.update()
  end

  # ── Categories ──────────────────────────────────────────────────────────

  @doc "Returns all categories as a tree (parent → children)."
  def list_categories do
    CategoryQueries.base_query() |> Repo.all()
  end

  @doc "Gets a category. Raises if not found."
  def get_category!(id), do: Repo.get!(ProductCategory, id)

  @doc "Creates a category."
  def create_category(attrs) do
    %ProductCategory{}
    |> ProductCategory.changeset(attrs)
    |> Repo.insert()
  end

  @doc "Updates a category."
  def update_category(%ProductCategory{} = category, attrs) do
    category
    |> ProductCategory.changeset(attrs)
    |> Repo.update()
  end

  # ── Reference Data ──────────────────────────────────────────────────────

  @doc "Returns all units of measure."
  def list_units_of_measure, do: Repo.all(from u in UnitOfMeasure, order_by: u.name)

  @doc "Returns all certifications."
  def list_certifications, do: Repo.all(from c in Certification, order_by: c.name)

  @doc "Returns all countries."
  def list_countries, do: Repo.all(from c in Country, order_by: c.name)

  @doc "Returns all tags."
  def list_tags, do: Repo.all(from t in Tag, order_by: t.name)

  # ── PubSub ──────────────────────────────────────────────────────────────

  defp broadcast_change({:ok, product} = result, event) do
    Phoenix.PubSub.broadcast(Pip.PubSub, "catalog:products", {event, product})
    result
  end

  defp broadcast_change(error, _event), do: error
end
