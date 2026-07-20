defmodule PipWeb.Live.Analyze.MarketIntelligenceDashboardLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Analysis

  @impl true
  def mount(_params, _session, socket) do
    snapshots = Analysis.list_market_intelligence_snapshots(limit: 20)

    socket =
      socket
      |> assign(:page_title, "Market Intelligence Dashboard")
      |> assign(:snapshots, snapshots)

    {:ok, socket}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="mx-auto max-w-7xl space-y-6">
        <div class="flex flex-wrap items-start justify-between gap-4">
          <div>
            <p class="text-sm font-semibold uppercase tracking-[0.3em] text-violet-600">
              Market Intelligence
            </p>
            <h1 class="text-3xl font-black">Dashboard</h1>
            <p class="mt-2 text-sm text-base-content/70">
              Historical snapshots, supplier signals, and competitor signals captured across completed analysis runs.
            </p>
          </div>
          <.link navigate="/analyze" class="btn btn-ghost btn-sm gap-2">
            <.icon name="hero-arrow-left" class="w-4 h-4" /> Back to analysis
          </.link>
        </div>

        <div class="grid gap-4 lg:grid-cols-3">
          <div class="card border border-base-300 bg-base-200 shadow-sm">
            <div class="card-body">
              <p class="text-xs uppercase tracking-wider text-base-content/50">Tracked snapshots</p>
              <p class="mt-2 text-3xl font-black">{length(@snapshots)}</p>
            </div>
          </div>
          <div class="card border border-base-300 bg-base-200 shadow-sm">
            <div class="card-body">
              <p class="text-xs uppercase tracking-wider text-base-content/50">Top score</p>
              <p class="mt-2 text-3xl font-black">{top_score(@snapshots)}%</p>
            </div>
          </div>
          <div class="card border border-base-300 bg-base-200 shadow-sm">
            <div class="card-body">
              <p class="text-xs uppercase tracking-wider text-base-content/50">Latest focus</p>
              <p class="mt-2 text-lg font-semibold">{latest_product(@snapshots)}</p>
            </div>
          </div>
        </div>

        <div class="card border border-base-300 bg-base-200 shadow-sm">
          <div class="card-body p-5">
            <div class="flex items-center justify-between">
              <h2 class="font-semibold">Historical run snapshots</h2>
              <span class="badge badge-outline">Live from persisted intelligence</span>
            </div>
            <div class="mt-4 space-y-3">
              <%= for snapshot <- @snapshots do %>
                <div class="rounded-xl border border-base-300 bg-base-100/80 p-4">
                  <div class="flex flex-wrap items-center justify-between gap-3">
                    <div>
                      <p class="font-semibold">{snapshot.product_name}</p>
                      <p class="text-sm text-base-content/60">
                        Snapshot captured {Calendar.strftime(snapshot.inserted_at, "%b %d, %Y")}
                      </p>
                    </div>
                    <div class="flex items-center gap-2">
                      <span class="badge badge-outline">{snapshot.recommendation || "—"}</span>
                      <span class="badge badge-primary">{snapshot.score_overall || 0}%</span>
                    </div>
                  </div>
                  <div class="mt-3 grid gap-3 sm:grid-cols-3">
                    <div class="rounded-lg bg-base-200/70 p-3">
                      <p class="text-xs uppercase tracking-wider text-base-content/50">Demand</p>
                      <p class="mt-1 font-semibold">{snapshot.score_demand || 0}%</p>
                    </div>
                    <div class="rounded-lg bg-base-200/70 p-3">
                      <p class="text-xs uppercase tracking-wider text-base-content/50">Competition</p>
                      <p class="mt-1 font-semibold">{snapshot.score_competition || 0}%</p>
                    </div>
                    <div class="rounded-lg bg-base-200/70 p-3">
                      <p class="text-xs uppercase tracking-wider text-base-content/50">Confidence</p>
                      <p class="mt-1 font-semibold">{snapshot.confidence_score || 0}%</p>
                    </div>
                  </div>
                  <div class="mt-3">
                    <.link
                      navigate={~p"/analyze/#{snapshot.run_id}"}
                      class="link link-primary text-sm"
                    >
                      Open report details
                    </.link>
                  </div>
                </div>
              <% end %>
            </div>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp top_score([]), do: 0

  defp top_score(snapshots) do
    snapshots
    |> Enum.map(& &1.score_overall)
    |> Enum.reject(&is_nil/1)
    |> Enum.max(fn -> 0 end)
  end

  defp latest_product([]), do: "No snapshots yet"
  defp latest_product([snapshot | _]), do: snapshot.product_name
end
