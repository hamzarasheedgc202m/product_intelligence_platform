defmodule Pip.Accounts.User do
  @moduledoc """
  User schema for the Accounts context.

  Represents a platform user with role-based access control.
  Authentication is token-based (no session cookies for API access).

  ## Status lifecycle
  - `:active`   — can log in and use the platform
  - `:inactive` — deactivated by admin
  - `:invited`  — created by admin, pending first login
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "users" do
    field :email, :string
    field :full_name, :string
    field :phone, :string
    field :avatar_url, :string
    field :status, Ecto.Enum, values: [:active, :inactive, :invited], default: :active
    field :is_active, :boolean, default: true
    field :last_login_at, :utc_datetime_usec
    field :deactivated_at, :utc_datetime_usec

    # Virtual field — never stored, only used during registration/password change
    field :password, :string, virtual: true, redact: true
    field :hashed_password, :string, redact: true

    has_many :user_roles, Pip.Accounts.UserRole
    has_many :roles, through: [:user_roles, :role]
    has_many :user_tokens, Pip.Accounts.UserToken

    timestamps()
  end

  @doc "Changeset for user registration — hashes password."
  def registration_changeset(user, attrs, opts \\ []) do
    user
    |> cast(attrs, [:email, :password, :full_name, :phone])
    |> validate_required([:email, :password, :full_name])
    |> validate_email(opts)
    |> validate_password(opts)
  end

  @doc "Changeset for profile updates (no password)."
  def profile_changeset(user, attrs) do
    user
    |> cast(attrs, [:full_name, :phone, :avatar_url])
    |> validate_required([:full_name])
    |> validate_length(:full_name, min: 2, max: 100)
  end

  @doc "Verifies a password against the stored hash."
  def valid_password?(%__MODULE__{hashed_password: hashed_password}, password)
      when is_binary(hashed_password) and byte_size(password) > 0 do
    Bcrypt.verify_pass(password, hashed_password)
  end

  def valid_password?(_, _) do
    Bcrypt.no_user_verify()
    false
  end

  # ── Private helpers ────────────────────────────────────────────────────

  defp validate_email(changeset, opts) do
    changeset
    |> validate_required([:email])
    |> validate_format(:email, ~r/^[^\s]+@[^\s]+$/, message: "must have the @ sign and no spaces")
    |> validate_length(:email, max: 160)
    |> maybe_validate_unique_email(opts)
  end

  defp maybe_validate_unique_email(changeset, opts) do
    if Keyword.get(opts, :validate_email, true) do
      changeset
      |> unsafe_validate_unique(:email, Pip.Repo)
      |> unique_constraint(:email)
    else
      changeset
    end
  end

  defp validate_password(changeset, opts) do
    changeset
    |> validate_required([:password])
    |> validate_length(:password, min: 12, max: 72)
    |> maybe_hash_password(opts)
  end

  defp maybe_hash_password(changeset, opts) do
    hash_password? = Keyword.get(opts, :hash_password, true)

    if hash_password? && changeset.valid? do
      changeset
      |> put_change(:hashed_password, Bcrypt.hash_pwd_salt(get_change(changeset, :password)))
      |> delete_change(:password)
    else
      changeset
    end
  end
end
