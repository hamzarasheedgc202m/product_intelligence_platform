defmodule PipWeb.Live.Admin.AuditLogLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_admin}
  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(_params, _session, socket) do
    logs =
      from(l in Pip.Administration.AuditLog, order_by: [desc: l.performed_at], limit: 100)
      |> Repo.all()

    {:ok, socket |> assign(:page_title, "Audit Log") |> assign(:logs, logs)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-5">
        <h1 class="text-2xl font-bold">Audit Log</h1>
        <div class="card bg-base-200 shadow-sm overflow-hidden">
          <div class="overflow-x-auto">
            <table class="table table-xs w-full">
              <thead>
                <tr class="border-b border-base-300">
                  <th>Time</th>
                  <th>Action</th>
                  <th>Resource</th>
                  <th>User</th>
                </tr>
              </thead>
              <tbody>
                <%= for log <- @logs do %>
                  <tr class="hover border-b border-base-300/50">
                    <td class="text-xs text-base-content/50 whitespace-nowrap">
                      {Calendar.strftime(log.performed_at, "%b %d %H:%M")}
                    </td>
                    <td><code class="text-xs">{log.action}</code></td>
                    <td class="text-xs">{log.resource_type}</td>
                    <td class="text-xs font-mono">{String.slice(to_string(log.user_id), 0, 8)}...</td>
                  </tr>
                <% end %>
                <%= if Enum.empty?(@logs) do %>
                  <tr>
                    <td colspan="4" class="text-center py-8 text-base-content/40">
                      No audit events yet.
                    </td>
                  </tr>
                <% end %>
              </tbody>
            </table>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
