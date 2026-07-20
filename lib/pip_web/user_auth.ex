defmodule PipWeb.UserAuth do
  @moduledoc """
  LiveView lifecycle hooks for authentication.
  Mount these in LiveView on_mount callbacks.
  """
  import Phoenix.LiveView

  alias Pip.Accounts

  def on_mount(:require_authenticated_user, _params, session, socket) do
    socket = mount_current_user(session, socket)

    if socket.assigns.current_user do
      {:cont, socket}
    else
      socket =
        socket
        |> put_flash(:error, "You must be logged in to access this page.")
        |> redirect(to: "/login")

      {:halt, socket}
    end
  end

  def on_mount(:mount_current_user, _params, session, socket) do
    {:cont, mount_current_user(session, socket)}
  end

  def on_mount(:require_admin, _params, session, socket) do
    socket = mount_current_user(session, socket)
    user = socket.assigns.current_user

    cond do
      is_nil(user) ->
        socket =
          socket
          |> put_flash(:error, "You must be logged in.")
          |> redirect(to: "/login")

        {:halt, socket}

      has_role?(user, "super_admin") or has_role?(user, "admin") ->
        {:cont, socket}

      true ->
        socket =
          socket
          |> put_flash(:error, "You are not authorised to access this page.")
          |> redirect(to: "/dashboard")

        {:halt, socket}
    end
  end

  # ── Private ─────────────────────────────────────────────────────────────

  defp mount_current_user(session, socket) do
    Phoenix.Component.assign_new(socket, :current_user, fn ->
      if token = session["user_token"] do
        Accounts.get_user_by_session_token(token)
      end
    end)
  end

  defp has_role?(nil, _slug), do: false

  defp has_role?(%{user_roles: user_roles} = _user, slug)
       when is_list(user_roles) do
    Enum.any?(user_roles, fn ur -> ur.role && ur.role.slug == slug end)
  end

  defp has_role?(user, slug) do
    Pip.Accounts.has_role?(user, slug)
  end
end
