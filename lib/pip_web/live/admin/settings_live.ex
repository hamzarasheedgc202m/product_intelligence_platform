defmodule PipWeb.Live.Admin.SettingsLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_admin}
  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(_params, _session, socket) do
    settings = from(s in Pip.Administration.SystemSetting, order_by: s.key) |> Repo.all()
    {:ok, socket |> assign(:page_title, "System Settings") |> assign(:settings, settings)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-5">
        <h1 class="text-2xl font-bold">System Settings</h1>
        <div class="card bg-base-200 shadow-sm overflow-hidden">
          <table class="table table-sm w-full">
            <thead>
              <tr class="border-b border-base-300">
                <th>Key</th>
                <th>Value</th>
                <th>Description</th>
              </tr>
            </thead>
            <tbody>
              <%= for setting <- @settings do %>
                <tr class="hover border-b border-base-300/50">
                  <td><code class="text-xs">{setting.key}</code></td>
                  <td class="text-sm">{setting.value}</td>
                  <td class="text-xs text-base-content/50">{setting.description}</td>
                </tr>
              <% end %>
              <%= if Enum.empty?(@settings) do %>
                <tr>
                  <td colspan="3" class="text-center py-8 text-base-content/40">
                    No settings configured yet.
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
