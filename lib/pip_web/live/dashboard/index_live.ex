defmodule PipWeb.Live.Dashboard.IndexLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Repo
  alias Pip.Analysis
  import Ecto.Query

  @impl true
  def mount(_params, _session, socket) do
    # Summary stats
    product_count = Repo.aggregate(Pip.Catalog.Product, :count)
    pending_count = count_by_status(:pending_approval)
    approved_count = count_by_status(:approved)
    draft_count = count_by_status(:draft)
    analysis_count = Repo.aggregate(Pip.Analysis.AnalysisRun, :count)

    recent_analyses = Analysis.list_runs(limit: 5)

    # Recent products
    recent_products =
      from(p in Pip.Catalog.Product,
        order_by: [desc: p.inserted_at],
        limit: 8,
        preload: [:category]
      )
      |> Repo.all()

    # Pending approvals
    pending_approvals =
      from(w in Pip.DecisionEngine.ApprovalWorkflow,
        where: w.status == :pending,
        order_by: [desc: w.inserted_at],
        limit: 5,
        preload: [:product]
      )
      |> Repo.all()

    {:ok,
     socket
     |> assign(:page_title, "Dashboard")
     |> assign(:product_count, product_count)
     |> assign(:pending_count, pending_count)
     |> assign(:approved_count, approved_count)
     |> assign(:draft_count, draft_count)
     |> assign(:analysis_count, analysis_count)
     |> assign(:recent_analyses, recent_analyses)
     |> assign(:recent_products, recent_products)
     |> assign(:pending_approvals, pending_approvals)}
  end

  defp count_by_status(status) do
    Repo.aggregate(
      from(p in Pip.Catalog.Product, where: p.status == ^status),
      :count
    )
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-6">
        <%!-- Page header --%>
        <div class="flex flex-wrap items-center justify-between gap-4">
          <div>
            <h1 class="text-2xl font-bold">Dashboard</h1>
            <p class="text-base-content/60 text-sm mt-1">
              Welcome back, {@current_user && @current_user.full_name}
            </p>
          </div>
          <.link navigate="/analyze" class="btn btn-primary gap-2">
            <.icon name="hero-sparkles" class="w-4 h-4" /> Analyze Product
          </.link>
        </div>

        <%!-- AI Analysis hero --%>
        <div class="card bg-gradient-to-r from-violet-600 to-indigo-600 text-white shadow-xl">
          <div class="card-body p-6 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div>
              <p class="text-violet-200 text-xs font-semibold uppercase tracking-wider">
                AI Product Intelligence
              </p>
              <h2 class="text-xl font-bold mt-1">
                Enter a product name. Get a full Pakistan market report.
              </h2>
              <p class="text-violet-200 text-sm mt-1">{@analysis_count} analyses completed</p>
            </div>
            <.link
              navigate="/analyze"
              class="btn bg-white text-violet-700 hover:bg-violet-50 border-0 gap-2 shrink-0"
            >
              <.icon name="hero-sparkles" class="w-4 h-4" /> Start Analysis
            </.link>
          </div>
        </div>

        <%!-- KPI cards --%>
        <div class="grid grid-cols-2 lg:grid-cols-4 gap-4">
          <.stat_card
            label="Total Products"
            value={@product_count}
            icon="hero-cube"
            color="from-indigo-500 to-indigo-600"
            href="/products"
          />
          <.stat_card
            label="Draft"
            value={@draft_count}
            icon="hero-pencil-square"
            color="from-slate-500 to-slate-600"
            href="/products?status=draft"
          />
          <.stat_card
            label="Pending Approval"
            value={@pending_count}
            icon="hero-clock"
            color="from-amber-500 to-orange-500"
            href="/approvals"
          />
          <.stat_card
            label="Approved"
            value={@approved_count}
            icon="hero-check-circle"
            color="from-emerald-500 to-green-600"
            href="/products?status=approved"
          />
        </div>

        <div class="grid lg:grid-cols-2 gap-6">
          <%!-- Recent AI analyses --%>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-4">
              <div class="flex items-center justify-between mb-3">
                <h2 class="card-title text-base">Recent AI Analyses</h2>
                <.link navigate="/analyze/history" class="text-indigo-500 text-sm hover:underline">
                  View all
                </.link>
              </div>
              <div class="space-y-2">
                <%= for run <- @recent_analyses do %>
                  <.link
                    navigate={
                      if run.status == "completed", do: ~p"/analyze/#{run.id}", else: ~p"/analyze"
                    }
                    class="flex items-center gap-3 p-2 rounded-lg hover:bg-base-300 transition-colors group"
                  >
                    <div class="w-9 h-9 rounded-lg bg-gradient-to-br from-violet-100 to-indigo-100 dark:from-violet-900/30 dark:to-indigo-900/30 flex items-center justify-center shrink-0">
                      <.icon
                        name="hero-sparkles"
                        class="w-4 h-4 text-violet-600 dark:text-violet-400"
                      />
                    </div>
                    <div class="flex-1 min-w-0">
                      <p class="text-sm font-medium truncate group-hover:text-violet-600 transition-colors">
                        {run.product_name}
                      </p>
                      <p class="text-xs text-base-content/50">v{run.version}</p>
                    </div>
                    <%= if run.report && run.report.overall_score do %>
                      <span class="badge badge-sm badge-success font-bold">
                        {run.report.overall_score}%
                      </span>
                    <% end %>
                  </.link>
                <% end %>
                <%= if Enum.empty?(@recent_analyses) do %>
                  <div class="text-center py-8 text-base-content/40">
                    <.icon name="hero-sparkles" class="w-10 h-10 mx-auto mb-2" />
                    <p class="text-sm">No analyses yet</p>
                    <.link navigate="/analyze" class="btn btn-primary btn-sm mt-3">
                      Analyze first product
                    </.link>
                  </div>
                <% end %>
              </div>
            </div>
          </div>

          <%!-- Pending approvals --%>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-4">
              <div class="flex items-center justify-between mb-3">
                <h2 class="card-title text-base">Pending Approvals</h2>
                <.link navigate="/approvals" class="text-indigo-500 text-sm hover:underline">
                  View all
                </.link>
              </div>
              <div class="space-y-2">
                <%= for workflow <- @pending_approvals do %>
                  <.link
                    navigate={"/products/#{workflow.product_id}/approve"}
                    class="flex items-center gap-3 p-2 rounded-lg hover:bg-base-300 transition-colors group"
                  >
                    <div class="w-9 h-9 rounded-lg bg-amber-100 dark:bg-amber-900/30 flex items-center justify-center shrink-0">
                      <.icon name="hero-clock" class="w-4 h-4 text-amber-600" />
                    </div>
                    <div class="flex-1 min-w-0">
                      <p class="text-sm font-medium truncate group-hover:text-indigo-600 transition-colors">
                        {workflow.product && workflow.product.name}
                      </p>
                      <p class="text-xs text-base-content/50">Stage {workflow.current_stage} of 3</p>
                    </div>
                    <span class="badge badge-warning badge-sm">Pending</span>
                  </.link>
                <% end %>
                <%= if Enum.empty?(@pending_approvals) do %>
                  <div class="text-center py-8 text-base-content/40">
                    <.icon name="hero-check-circle" class="w-10 h-10 mx-auto mb-2 text-emerald-500" />
                    <p class="text-sm">All clear — no pending approvals</p>
                  </div>
                <% end %>
              </div>
            </div>
          </div>
        </div>

        <%!-- Quick actions --%>
        <div class="card bg-base-200 shadow-sm">
          <div class="card-body p-4">
            <h2 class="card-title text-base mb-3">Quick Actions</h2>
            <div class="flex flex-wrap gap-2">
              <.link navigate="/analyze" class="btn btn-primary btn-sm gap-2">
                <.icon name="hero-sparkles" class="w-4 h-4" /> AI Analysis
              </.link>
              <.link navigate="/products" class="btn btn-ghost btn-sm gap-2">
                <.icon name="hero-magnifying-glass" class="w-4 h-4" /> Browse Products
              </.link>
              <.link navigate="/approvals" class="btn btn-ghost btn-sm gap-2">
                <.icon name="hero-clock" class="w-4 h-4" /> Review Approvals
              </.link>
              <.link navigate="/reports" class="btn btn-ghost btn-sm gap-2">
                <.icon name="hero-chart-bar" class="w-4 h-4" /> View Reports
              </.link>
            </div>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end

  attr :label, :string, required: true
  attr :value, :any, required: true
  attr :icon, :string, required: true
  attr :color, :string, required: true
  attr :href, :string, default: "#"

  defp stat_card(assigns) do
    ~H"""
    <.link navigate={@href} class="card bg-base-200 shadow-sm hover:shadow-md transition-shadow group">
      <div class="card-body p-4">
        <div class="flex items-start justify-between">
          <div>
            <p class="text-xs font-medium text-base-content/60 uppercase tracking-wide">{@label}</p>
            <p class="text-3xl font-bold mt-1 group-hover:text-indigo-600 transition-colors">
              {@value}
            </p>
          </div>
          <div class={"w-10 h-10 rounded-xl bg-gradient-to-br #{@color} flex items-center justify-center shadow-sm"}>
            <.icon name={@icon} class="w-5 h-5 text-white" />
          </div>
        </div>
      </div>
    </.link>
    """
  end
end
