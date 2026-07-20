defmodule PipWeb.Live.ERP.SyncJobLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}
  alias Pip.Repo

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    job = Repo.get!(Pip.ERPIntegration.ERPSyncJob, id) |> Repo.preload(:product)
    {:ok, socket |> assign(:page_title, "Sync Job") |> assign(:job, job)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-2xl space-y-6">
        <div class="flex items-center gap-3">
          <.link navigate="/erp" class="btn btn-ghost btn-sm btn-circle">
            <.icon name="hero-arrow-left" class="w-4 h-4" />
          </.link>
          <h1 class="text-2xl font-bold">Sync Job Detail</h1>
        </div>
        <div class="card bg-base-200 shadow-sm">
          <div class="card-body p-5 space-y-3">
            <dl class="grid sm:grid-cols-2 gap-3">
              <div>
                <dt class="text-xs text-base-content/50">Product</dt>
                <dd class="font-medium">{@job.product && @job.product.name}</dd>
              </div>
              <div>
                <dt class="text-xs text-base-content/50">Status</dt>
                <dd><span class="badge badge-sm">{@job.status}</span></dd>
              </div>
              <div>
                <dt class="text-xs text-base-content/50">ERP Item Code</dt>
                <dd class="font-mono">{@job.erp_item_code || "—"}</dd>
              </div>
              <div>
                <dt class="text-xs text-base-content/50">Attempt</dt>
                <dd>{@job.attempt_count}</dd>
              </div>
            </dl>
            <%= if @job.error_message do %>
              <div class="alert alert-error text-sm">
                <pre class="whitespace-pre-wrap"><%= @job.error_message %></pre>
              </div>
            <% end %>
            <%= if @job.response_body do %>
              <div class="form-control">
                <label class="label"><span class="label-text text-xs">ERPNext Response</span></label>
                <pre class="bg-base-300 rounded p-3 text-xs overflow-auto max-h-48"><%= Jason.encode!(@job.response_body, pretty: true) %></pre>
              </div>
            <% end %>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
