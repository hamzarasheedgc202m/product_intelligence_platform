defmodule Pip.Accounts.UserToken do
  @moduledoc """
  UserToken schema for session and email confirmation tokens.

  Uses cryptographically secure random tokens stored as hashed values.
  The raw token is sent to the user; only the hash is stored in the DB.
  """

  use Ecto.Schema
  import Ecto.Query

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  # Validity windows
  @session_validity_in_days 60
  @rand_size 32

  schema "user_tokens" do
    field :token, :binary
    field :context, :string
    field :sent_to, :string

    belongs_to :user, Pip.Accounts.User

    timestamps(updated_at: false)
  end

  @doc "Builds a session token. Returns `{raw_token, schema}`."
  def build_session_token(user) do
    token = :crypto.strong_rand_bytes(@rand_size)

    {token,
     %Pip.Accounts.UserToken{
       token: :crypto.hash(:sha256, token),
       context: "session",
       user_id: user.id
     }}
  end

  @doc "Checks that the token is valid and returns the query to fetch the user."
  def verify_session_token_query(token) do
    hashed = :crypto.hash(:sha256, token)

    query =
      from t in __MODULE__,
        join: u in assoc(t, :user),
        where:
          t.token == ^hashed and t.context == "session" and
            t.inserted_at > ago(@session_validity_in_days, "day"),
        select: u

    {:ok, query}
  end

  @doc "Returns the token struct for the given token value and context."
  def by_token_and_context_query(token, context) do
    hashed = :crypto.hash(:sha256, token)
    from t in __MODULE__, where: t.token == ^hashed and t.context == ^context
  end
end
