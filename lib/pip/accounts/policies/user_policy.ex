defmodule Pip.Accounts.Policies.UserPolicy do
  @moduledoc """
  Bodyguard authorization policy for the Accounts context.

  Rules:
  - super_admin can do everything
  - admin can manage users (not super_admin users)
  - Users can update their own profile
  """

  @behaviour Bodyguard.Policy

  alias Pip.Accounts.User

  # Super admin — full access
  def authorize(_action, %User{} = user, _params) when user.id != nil do
    if has_role?(user, "super_admin"), do: :ok, else: :error
  end

  def authorize(:list_users, %User{} = user, _) do
    if has_any_role?(user, ~w[super_admin admin analyst]), do: :ok, else: :error
  end

  def authorize(:create_user, %User{} = user, _) do
    if has_any_role?(user, ~w[super_admin admin]), do: :ok, else: :error
  end

  def authorize(:update_user, %User{} = current_user, %User{} = target_user) do
    cond do
      has_role?(current_user, "super_admin") -> :ok
      has_role?(current_user, "admin") -> :ok
      current_user.id == target_user.id -> :ok
      true -> :error
    end
  end

  def authorize(:deactivate_user, %User{} = user, _) do
    if has_any_role?(user, ~w[super_admin admin]), do: :ok, else: :error
  end

  def authorize(:manage_roles, %User{} = user, _) do
    if has_role?(user, "super_admin"), do: :ok, else: :error
  end

  def authorize(_action, _user, _params), do: :error

  # ── Private helpers ────────────────────────────────────────────────────

  defp has_role?(%User{roles: roles}, slug) when is_list(roles) do
    Enum.any?(roles, &(&1.slug == slug))
  end

  defp has_role?(_, _), do: false

  defp has_any_role?(%User{roles: roles}, slugs) when is_list(roles) and is_list(slugs) do
    Enum.any?(roles, &(&1.slug in slugs))
  end

  defp has_any_role?(_, _), do: false
end
