defmodule PipWeb.Live.ERP.SyncDashboardLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.ERPIntegration
  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(_params, _session, socket) do
    sync_jobs =
      from(j in Pip.ERPIntegration.ERPSyncJob,
        order_by: [desc: j.inserted_at],
        limit: 50,
        preload: [:product]
      )
      |> Repo.all()

    stats = %{
      total: Repo.aggregate(Pip.ERPIntegration.ERPSyncJob, :count),
      success: count_jobs(:completed),
      failed: count_jobs(:failed),
      pending: count_jobs(:pending)
    }

    {:ok,
     socket
     |> assign(:page_title, "ERP Sync")
     |> assign(:sync_jobs, sync_jobs)
     |> assign(:stats, stats)}
  end

  @impl true
  def handle_event("sync_product", %{"id" => product_id}, socket) do
    user_id = socket.assigns.current_user.id

    case ERPIntegration.enqueue_sync(product_id, user_id) do
      {:ok, _job} ->
        {:noreply, put_flash(socket, :info, "Sync job queued.")}

      {:error, :product_not_approved} ->
        {:noreply, put_flash(socket, :error, "Only approved products can be synced.")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, inspect(reason))}
    end
  end

  defp count_jobs(status) do
    Repo.aggregate(from(j in Pip.ERPIntegration.ERPSyncJob, where: j.status == ^status), :count)
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-5">
        <div>
          <h1 class="text-2xl font-bold">ERP Sync Dashboard</h1>
          <p class="text-base-content/60 text-sm">One-way synchronisation to ERPNext</p>
        </div>

        <div class="grid grid-cols-2 sm:grid-cols-4 gap-4">
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-4">
              <p class="text-xs text-base-content/60">Total Jobs</p>
              <p class="text-3xl font-bold">{@stats.total}</p>
            </div>
          </div>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-4">
              <p class="text-xs text-emerald-600">Successful</p>
              <p class="text-3xl font-bold text-emerald-600">{@stats.success}</p>
            </div>
          </div>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-4">
              <p class="text-xs text-red-600">Failed</p>
              <p class="text-3xl font-bold text-red-600">{@stats.failed}</p>
            </div>
          </div>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-4">
              <p class="text-xs text-amber-600">Pending</p>
              <p class="text-3xl font-bold text-amber-600">{@stats.pending}</p>
            </div>
          </div>
        </div>

        <div class="card bg-base-200 shadow-sm overflow-hidden">
          <div class="overflow-x-auto">
            <table class="table table-sm w-full">
              <thead>
                <tr class="border-b border-base-300">
                  <th>Product</th>
                  <th>Status</th>
                  <th>ERP Item Code</th>
                  <th>Synced At</th>
                  <th>Actions</th>
                </tr>
              </thead>
              <tbody>
                <%= for job <- @sync_jobs do %>
                  <tr class="hover border-b border-base-300/50">
                    <td class="font-medium">{(job.product && job.product.name) || job.product_id}</td>
                    <td>
                      <span class={"badge badge-sm #{status_badge(job.status)}"}>{job.status}</span>
                    </td>
                    <td class="font-mono text-xs">{job.erp_item_code || "—"}</td>
                    <td class="text-xs text-base-content/50">
                      {if job.completed_at,
                        do: Calendar.strftime(job.completed_at, "%b %d %H:%M"),
                        else: "—"}
                    </td>
                    <td>
                      <.link navigate={"/erp/#{job.id}"} class="btn btn-ghost btn-xs">
                        <.icon name="hero-eye" class="w-3.5 h-3.5" />
                      </.link>
                    </td>
                  </tr>
                <% end %>
                <%= if Enum.empty?(@sync_jobs) do %>
                  <tr>
                    <td colspan="5" class="text-center py-8 text-base-content/40">
                      No sync jobs yet.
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

  defp status_badge(:success), do: "badge-success"
  defp status_badge(:failed), do: "badge-error"
  defp status_badge(:pending), do: "badge-warning"
  defp status_badge(_), do: "badge-ghost"
end
