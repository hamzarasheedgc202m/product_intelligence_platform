defmodule Pip.Catalog.Policies.ProductPolicy do
  @moduledoc """
  Bodyguard authorization policy for the Catalog context.

  Who can do what with products:
  - super_admin/admin: everything
  - product_manager: create, update, transition status, archive
  - researcher: update products assigned to them
  - analyst/viewer: read only
  - approver_*: read + approve/reject in approval stage
  """

  @behaviour Bodyguard.Policy

  alias Pip.Accounts.User
  alias Pip.Catalog.Product

  def authorize(:list_products, %User{} = _user, _), do: :ok

  def authorize(:show_product, %User{} = _user, _), do: :ok

  def authorize(:create_product, %User{} = user, _) do
    if has_any_role?(user, ~w[super_admin admin product_manager]), do: :ok, else: :error
  end

  def authorize(:update_product, %User{} = user, %Product{} = product) do
    cond do
      has_any_role?(user, ~w[super_admin admin product_manager]) -> :ok
      has_role?(user, "researcher") and product.assigned_to == user.id -> :ok
      true -> :error
    end
  end

  def authorize(:transition_status, %User{} = user, _) do
    if has_any_role?(user, ~w[super_admin admin product_manager]), do: :ok, else: :error
  end

  def authorize(:archive_product, %User{} = user, _) do
    if has_any_role?(user, ~w[super_admin admin product_manager]), do: :ok, else: :error
  end

  def authorize(_action, _user, _params), do: :error

  defp has_role?(%User{roles: roles}, slug) when is_list(roles),
    do: Enum.any?(roles, &(&1.slug == slug))

  defp has_role?(_, _), do: false

  defp has_any_role?(%User{roles: roles}, slugs) when is_list(roles) and is_list(slugs),
    do: Enum.any?(roles, &(&1.slug in slugs))

  defp has_any_role?(_, _), do: false
end
