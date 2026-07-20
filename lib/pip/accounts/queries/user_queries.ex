defmodule Pip.Accounts.Queries.UserQueries do
  @moduledoc "Composable Ecto queries for the User schema."

  import Ecto.Query

  alias Pip.Accounts.User

  @doc "Base query — active users only by default."
  def base_query do
    from u in User,
      where: u.is_active == true,
      order_by: [asc: u.full_name]
  end

  @doc "Apply filters from params map."
  def apply_filters(query, params) do
    Enum.reduce(params, query, fn
      {"search", search}, q when is_binary(search) and search != "" ->
        term = "%#{search}%"
        from u in q, where: ilike(u.full_name, ^term) or ilike(u.email, ^term)

      {"status", status}, q when status in ["active", "inactive", "invited"] ->
        from u in q, where: u.status == ^String.to_existing_atom(status)

      {"role", role_slug}, q when is_binary(role_slug) and role_slug != "" ->
        from u in q,
          join: ur in assoc(u, :user_roles),
          join: r in assoc(ur, :role),
          where: r.slug == ^role_slug

      _other, q ->
        q
    end)
  end
end
