defmodule PipWeb.Plugs.RequireAuthPlug do
  @moduledoc """
  Plug that redirects unauthenticated users to the login page.
  Use in pipelines that require a logged-in user.
  """
  import Plug.Conn
  import Phoenix.Controller

  def init(opts), do: opts

  def call(conn, _opts) do
    if conn.assigns[:current_user] do
      conn
    else
      conn
      |> put_flash(:error, "You must be logged in to access this page.")
      |> redirect(to: "/login")
      |> halt()
    end
  end
end
