defmodule Pip.Catalog.Queries.CategoryQueries do
  @moduledoc "Composable Ecto queries for the ProductCategory schema."

  import Ecto.Query

  alias Pip.Catalog.ProductCategory

  @doc "Base query — active categories ordered by level and sort_order."
  def base_query do
    from c in ProductCategory,
      where: c.is_active == true,
      order_by: [asc: c.level, asc: c.sort_order, asc: c.name],
      preload: [:children]
  end

  @doc "Returns only top-level (level 1) categories."
  def top_level do
    from c in ProductCategory,
      where: c.is_active == true and is_nil(c.parent_id),
      order_by: [asc: c.sort_order, asc: c.name]
  end

  @doc "Returns categories for select dropdown — flat list with indentation hints."
  def for_select do
    from c in ProductCategory,
      where: c.is_active == true,
      order_by: [asc: c.level, asc: c.sort_order, asc: c.name],
      select: {c.name, c.id, c.level}
  end
end
