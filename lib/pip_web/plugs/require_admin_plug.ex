defmodule PipWeb.Plugs.RequireAdminPlug do
  import Plug.Conn
  import Phoenix.Controller

  alias Pip.Accounts

  def init(opts), do: opts

  def call(conn, _opts) do
    user = conn.assigns[:current_user]

    cond do
      is_nil(user) ->
        conn
        |> put_flash(:error, "You must be logged in.")
        |> redirect(to: "/login")
        |> halt()

      admin?(user) ->
        conn

      true ->
        conn
        |> put_flash(:error, "You are not authorised to access this page.")
        |> redirect(to: "/dashboard")
        |> halt()
    end
  end

  defp admin?(nil), do: false

  defp admin?(user) do
    Accounts.has_role?(user, "super_admin") or Accounts.has_role?(user, "admin")
  end
end
