defmodule Pip.Catalog.Queries.ProductQueries do
  @moduledoc "Composable Ecto queries for the Product schema."

  import Ecto.Query

  alias Pip.Catalog.Product

  @doc "Base query — excludes archived products by default."
  def base_query do
    from p in Product,
      where: p.status != :archived,
      preload: [:category, :images, :tags]
  end

  @doc "Apply filters from params map."
  def apply_filters(query, params) do
    Enum.reduce(params, query, fn
      {"search", s}, q when is_binary(s) and s != "" ->
        term = "%#{s}%"
        from p in q, where: ilike(p.name, ^term) or ilike(p.sku, ^term) or ilike(p.brand, ^term)

      {"status", status}, q when is_binary(status) and status != "" ->
        atom = String.to_existing_atom(status)
        from p in q, where: p.status == ^atom

      {"category_id", cat_id}, q when is_binary(cat_id) and cat_id != "" ->
        from p in q, where: p.category_id == ^cat_id

      {"assigned_to", user_id}, q when is_binary(user_id) and user_id != "" ->
        from p in q, where: p.assigned_to == ^user_id

      {"product_type", type}, q when is_binary(type) and type != "" ->
        atom = String.to_existing_atom(type)
        from p in q, where: p.product_type == ^atom

      _other, q ->
        q
    end)
  end

  @doc "Apply sort order."
  def apply_sort(query, params) do
    case Map.get(params, "sort") do
      "name_asc" -> from p in query, order_by: [asc: p.name]
      "name_desc" -> from p in query, order_by: [desc: p.name]
      "created_asc" -> from p in query, order_by: [asc: p.inserted_at]
      "created_desc" -> from p in query, order_by: [desc: p.inserted_at]
      _ -> from p in query, order_by: [desc: p.inserted_at]
    end
  end
end
