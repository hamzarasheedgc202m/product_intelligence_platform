defmodule PipWeb.Live.Reports.ReportsLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(_params, _session, socket) do
    stats = build_stats()
    {:ok, socket |> assign(:page_title, "Reports") |> assign(:stats, stats)}
  end

  defp build_stats do
    %{
      by_status: status_breakdown(),
      by_category: category_breakdown(),
      total_products: Repo.aggregate(Pip.Catalog.Product, :count),
      synced_count: count_status(:erp_synced),
      approved_count: count_status(:approved)
    }
  end

  defp count_status(s),
    do: Repo.aggregate(from(p in Pip.Catalog.Product, where: p.status == ^s), :count)

  defp status_breakdown do
    from(p in Pip.Catalog.Product, group_by: p.status, select: {p.status, count(p.id)})
    |> Repo.all()
    |> Enum.into(%{})
  end

  defp category_breakdown do
    from(p in Pip.Catalog.Product,
      join: c in Pip.Catalog.ProductCategory,
      on: p.category_id == c.id,
      group_by: c.name,
      select: {c.name, count(p.id)},
      order_by: [desc: count(p.id)],
      limit: 10
    )
    |> Repo.all()
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-6">
        <h1 class="text-2xl font-bold">Reports & Analytics</h1>

        <div class="grid grid-cols-2 sm:grid-cols-3 gap-4">
          <div class="card bg-gradient-to-br from-indigo-500 to-indigo-600 text-white shadow-sm">
            <div class="card-body p-4">
              <p class="text-indigo-100 text-xs">Total Products</p>
              <p class="text-4xl font-black">{@stats.total_products}</p>
            </div>
          </div>
          <div class="card bg-gradient-to-br from-emerald-500 to-green-600 text-white shadow-sm">
            <div class="card-body p-4">
              <p class="text-emerald-100 text-xs">Approved</p>
              <p class="text-4xl font-black">{@stats.approved_count}</p>
            </div>
          </div>
          <div class="card bg-gradient-to-br from-purple-500 to-purple-700 text-white shadow-sm">
            <div class="card-body p-4">
              <p class="text-purple-100 text-xs">Synced to ERP</p>
              <p class="text-4xl font-black">{@stats.synced_count}</p>
            </div>
          </div>
        </div>

        <div class="grid lg:grid-cols-2 gap-6">
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-5">
              <h2 class="font-semibold mb-4">Products by Status</h2>
              <div class="space-y-2">
                <%= for {status, count} <- @stats.by_status do %>
                  <div class="flex items-center gap-3">
                    <span class="text-xs w-32 capitalize">
                      {to_string(status) |> String.replace("_", " ")}
                    </span>
                    <div class="flex-1 bg-base-300 rounded-full h-2">
                      <div
                        class="h-2 rounded-full bg-indigo-500"
                        style={"width: #{min(count * 10, 100)}%"}
                      />
                    </div>
                    <span class="text-sm font-bold tabular-nums w-8 text-right">{count}</span>
                  </div>
                <% end %>
              </div>
            </div>
          </div>

          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-5">
              <h2 class="font-semibold mb-4">Top Categories by Product Count</h2>
              <div class="space-y-2">
                <%= for {cat, count} <- @stats.by_category do %>
                  <div class="flex items-center justify-between">
                    <span class="text-sm">{cat}</span>
                    <span class="badge badge-ghost badge-sm">{count}</span>
                  </div>
                <% end %>
                <%= if Enum.empty?(@stats.by_category) do %>
                  <p class="text-base-content/40 text-sm">No data yet.</p>
                <% end %>
              </div>
            </div>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
