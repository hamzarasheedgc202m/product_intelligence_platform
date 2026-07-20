defmodule Pip.Accounts do
  @moduledoc """
  The Accounts context.

  Manages users, roles, permissions, and authentication tokens.
  This is the single public API for all account-related operations.

  ## Bounded Context Responsibilities
  - User registration and authentication
  - Role and permission management
  - User token lifecycle
  - Session management
  """

  import Ecto.Query, warn: false

  alias Pip.Repo
  alias Pip.Accounts.{User, Role, UserRole, UserToken}
  alias Pip.Accounts.Queries.UserQueries

  # ── Users ──────────────────────────────────────────────────────────────

  @doc "Returns a list of users, optionally filtered."
  def list_users(params \\ %{}) do
    UserQueries.base_query()
    |> UserQueries.apply_filters(params)
    |> Repo.all()
  end

  @doc "Gets a single user by ID. Raises if not found."
  def get_user!(id), do: Repo.get!(User, id)

  @doc "Gets a single user by email. Returns nil if not found."
  def get_user_by_email(email) when is_binary(email) do
    Repo.get_by(User, email: String.downcase(email))
  end

  @doc "Gets a user by email and verifies password."
  def get_user_by_email_and_password(email, password)
      when is_binary(email) and is_binary(password) do
    user = get_user_by_email(email)
    if User.valid_password?(user, password), do: user
  end

  @doc "Registers a new user."
  def register_user(attrs) do
    %User{}
    |> User.registration_changeset(attrs)
    |> Repo.insert()
  end

  @doc "Updates a user's profile."
  def update_user(%User{} = user, attrs) do
    user
    |> User.profile_changeset(attrs)
    |> Repo.update()
  end

  @doc "Deactivates (soft-deletes) a user."
  def deactivate_user(%User{} = user) do
    user
    |> Ecto.Changeset.change(is_active: false, deactivated_at: DateTime.utc_now())
    |> Repo.update()
  end

  # ── Roles ──────────────────────────────────────────────────────────────

  @doc "Returns all roles."
  def list_roles, do: Repo.all(Role)

  @doc "Gets a role by ID. Raises if not found."
  def get_role!(id), do: Repo.get!(Role, id)

  @doc "Assigns a role to a user."
  def assign_role(%User{} = user, %Role{} = role) do
    %UserRole{}
    |> UserRole.changeset(%{user_id: user.id, role_id: role.id})
    |> Repo.insert(on_conflict: :nothing)
  end

  @doc "Removes a role from a user."
  def remove_role(%User{} = user, %Role{} = role) do
    Repo.delete_all(
      from ur in UserRole,
        where: ur.user_id == ^user.id and ur.role_id == ^role.id
    )
  end

  @doc "Checks if a user has a specific role slug."
  def has_role?(%User{id: user_id}, role_slug) when is_binary(role_slug) do
    query =
      from ur in Pip.Accounts.UserRole,
        join: r in assoc(ur, :role),
        where: ur.user_id == ^user_id and r.slug == ^role_slug,
        select: true,
        limit: 1

    Repo.exists?(query)
  end

  # ── Tokens ─────────────────────────────────────────────────────────────

  @doc "Generates a session token for a user."
  def generate_user_session_token(%User{} = user) do
    {token, user_token} = UserToken.build_session_token(user)
    Repo.insert!(user_token)
    token
  end

  @doc "Gets the user associated with a session token."
  def get_user_by_session_token(token) do
    {:ok, query} = UserToken.verify_session_token_query(token)
    Repo.one(query)
  end

  @doc "Deletes a session token."
  def delete_user_session_token(token) do
    Repo.delete_all(UserToken.by_token_and_context_query(token, "session"))
    :ok
  end
end
