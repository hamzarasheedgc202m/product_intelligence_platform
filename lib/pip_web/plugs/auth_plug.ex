defmodule PipWeb.Plugs.AuthPlug do
  @moduledoc """
  Plug that loads the current user from session token.

  Always runs in the browser pipeline. Sets:
  - `current_user` — the User struct if logged in, nil otherwise
  """
  import Plug.Conn

  alias Pip.Accounts

  def init(opts), do: opts

  def call(conn, _opts) do
    token = get_session(conn, :user_token)

    user =
      if token do
        case Accounts.get_user_by_session_token(token) do
          nil -> nil
          user -> user
        end
      end

    assign(conn, :current_user, user)
  end
end
