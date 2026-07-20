defmodule PipWeb.PageController do
  use PipWeb, :controller

  @doc "Root route — redirects to dashboard if logged in, otherwise to login."
  def home(conn, _params) do
    if conn.assigns[:current_user] do
      redirect(conn, to: ~p"/analyze")
    else
      redirect(conn, to: ~p"/login")
    end
  end
end
