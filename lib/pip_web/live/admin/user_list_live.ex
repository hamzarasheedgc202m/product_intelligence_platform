defmodule PipWeb.Live.Admin.UserListLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_admin}

  alias Pip.Accounts
  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(_params, _session, socket) do
    users =
      from(u in Pip.Accounts.User, order_by: [desc: u.inserted_at], preload: [:roles])
      |> Repo.all()

    {:ok, socket |> assign(:page_title, "Users") |> assign(:users, users)}
  end

  @impl true
  def handle_event("deactivate", %{"id" => id}, socket) do
    user = Accounts.get_user!(id)
    Accounts.deactivate_user(user)

    users =
      from(u in Pip.Accounts.User, order_by: [desc: u.inserted_at], preload: [:roles])
      |> Repo.all()

    {:noreply, socket |> assign(:users, users) |> put_flash(:info, "User deactivated.")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-5">
        <div class="flex items-center justify-between">
          <h1 class="text-2xl font-bold">Users ({length(@users)})</h1>
          <.link navigate="/admin/users/new" class="btn btn-primary btn-sm gap-2">
            <.icon name="hero-plus" class="w-4 h-4" /> New User
          </.link>
        </div>
        <div class="card bg-base-200 shadow-sm overflow-hidden">
          <table class="table table-sm w-full">
            <thead>
              <tr class="border-b border-base-300">
                <th>Name</th>
                <th>Email</th>
                <th>Roles</th>
                <th>Status</th>
                <th class="text-right">Actions</th>
              </tr>
            </thead>
            <tbody>
              <%= for user <- @users do %>
                <tr class="hover border-b border-base-300/50">
                  <td class="font-medium">{user.full_name}</td>
                  <td class="text-sm">{user.email}</td>
                  <td>
                    <%= for role <- user.roles do %>
                      <span class="badge badge-ghost badge-xs mr-1">{role.name}</span>
                    <% end %>
                  </td>
                  <td>
                    <span class={"badge badge-sm #{if user.is_active, do: "badge-success", else: "badge-error"}"}>
                      {if user.is_active, do: "Active", else: "Inactive"}
                    </span>
                  </td>
                  <td class="text-right">
                    <.link navigate={"/admin/users/#{user.id}"} class="btn btn-ghost btn-xs">
                      Edit
                    </.link>
                    <%= if user.is_active and user.id != @current_user.id do %>
                      <button
                        phx-click="deactivate"
                        phx-value-id={user.id}
                        class="btn btn-ghost btn-xs text-error"
                        data-confirm="Deactivate this user?"
                      >
                        Deactivate
                      </button>
                    <% end %>
                  </td>
                </tr>
              <% end %>
            </tbody>
          </table>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
