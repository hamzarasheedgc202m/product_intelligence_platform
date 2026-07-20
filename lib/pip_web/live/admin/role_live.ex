defmodule PipWeb.Live.Admin.RoleLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_admin}
  alias Pip.Repo

  @impl true
  def mount(_params, _session, socket) do
    roles = Repo.all(Pip.Accounts.Role)
    {:ok, socket |> assign(:page_title, "Roles") |> assign(:roles, roles)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-5">
        <h1 class="text-2xl font-bold">Platform Roles</h1>
        <div class="card bg-base-200 shadow-sm overflow-hidden">
          <table class="table table-sm w-full">
            <thead>
              <tr class="border-b border-base-300">
                <th>Name</th>
                <th>Slug</th>
                <th>Description</th>
                <th>System</th>
              </tr>
            </thead>
            <tbody>
              <%= for role <- @roles do %>
                <tr class="hover border-b border-base-300/50">
                  <td class="font-medium">{role.name}</td>
                  <td><code class="text-xs bg-base-300 px-1 py-0.5 rounded">{role.slug}</code></td>
                  <td class="text-sm text-base-content/60">{role.description}</td>
                  <td>{if role.is_system, do: "✓", else: ""}</td>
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
