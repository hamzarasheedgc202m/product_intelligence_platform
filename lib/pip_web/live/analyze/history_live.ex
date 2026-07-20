defmodule PipWeb.Live.Analyze.HistoryLive do
  @moduledoc "Lists all previous AI product analysis runs."
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Analysis

  @impl true
  def mount(_params, _session, socket) do
    runs = Analysis.list_runs(limit: 50)

    {:ok,
     socket
     |> assign(:page_title, "Analysis History")
     |> assign(:runs, runs)
     |> assign(:search, "")}
  end

  @impl true
  def handle_event("search", %{"q" => q}, socket) do
    {:noreply, assign(socket, :search, String.downcase(q))}
  end

  def handle_event("create_product", %{"run-id" => run_id}, socket) do
    case Analysis.create_product_from_run(run_id, socket.assigns.current_user) do
      {:ok, product} ->
        runs = Analysis.list_runs(limit: 50)

        {:noreply,
         socket
         |> assign(:runs, runs)
         |> put_flash(:info, "Product \"#{product.name}\" added to catalog.")
         |> push_navigate(to: ~p"/products/#{product.id}")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, "Could not create product: #{inspect(reason)}")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-6">
        <%!-- Header --%>
        <div class="flex items-center gap-4">
          <.link navigate="/analyze" class="btn btn-ghost btn-sm btn-circle">
            <.icon name="hero-arrow-left" class="w-4 h-4" />
          </.link>
          <div class="flex-1">
            <h1 class="text-2xl font-bold">Analysis History</h1>
            <p class="text-sm text-base-content/50">{length(@runs)} analyses run</p>
          </div>
          <.link navigate="/analyze" class="btn btn-primary btn-sm gap-2">
            <.icon name="hero-sparkles" class="w-4 h-4" /> New Analysis
          </.link>
        </div>

        <%!-- Search --%>
        <div class="relative max-w-sm">
          <.icon
            name="hero-magnifying-glass"
            class="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-base-content/40"
          />
          <input
            type="text"
            phx-change="search"
            name="q"
            placeholder="Filter by product name…"
            class="input input-bordered input-sm w-full pl-9"
          />
        </div>

        <%!-- Runs table --%>
        <div class="card bg-base-200 shadow-sm overflow-hidden">
          <div class="overflow-x-auto">
            <table class="table table-sm">
              <thead>
                <tr class="text-xs text-base-content/50 uppercase tracking-wider">
                  <th>Product</th>
                  <th>Version</th>
                  <th>Status</th>
                  <th>Overall Score</th>
                  <th>Recommendation</th>
                  <th>Workers</th>
                  <th>Date</th>
                  <th></th>
                </tr>
              </thead>
              <tbody>
                <%= for run <- filtered_runs(@runs, @search) do %>
                  <tr class="hover:bg-base-300 transition-colors">
                    <td>
                      <div class="flex items-center gap-2">
                        <div class="w-8 h-8 rounded-lg bg-gradient-to-br from-violet-100 to-indigo-100 dark:from-violet-900/30 dark:to-indigo-900/30 flex items-center justify-center shrink-0">
                          <.icon
                            name="hero-document-magnifying-glass"
                            class="w-4 h-4 text-violet-600 dark:text-violet-400"
                          />
                        </div>
                        <span class="font-medium text-sm">{run.product_name}</span>
                      </div>
                    </td>
                    <td><span class="badge badge-xs badge-ghost">v{run.version}</span></td>
                    <td>
                      <span class={run_status_class(run.status)}>
                        {String.capitalize(run.status)}
                      </span>
                    </td>
                    <td>
                      <%= if run.report && run.report.overall_score do %>
                        <div class="flex items-center gap-2">
                          <div class="w-16 bg-base-300 rounded-full h-1.5">
                            <div
                              class={score_bar_class(run.report.overall_score)}
                              style={"width: #{run.report.overall_score}%"}
                            />
                          </div>
                          <span class={"font-bold text-sm " <> score_text_class(run.report.overall_score)}>
                            {run.report.overall_score}%
                          </span>
                        </div>
                      <% else %>
                        <span class="text-base-content/30 text-xs">—</span>
                      <% end %>
                    </td>
                    <td>
                      <%= if run.report && run.report.recommendation do %>
                        <span class={recommendation_class(run.report.recommendation)}>
                          {format_recommendation(run.report.recommendation)}
                        </span>
                      <% else %>
                        <span class="text-base-content/30 text-xs">—</span>
                      <% end %>
                    </td>
                    <td>
                      <span class="text-xs text-base-content/50">
                        {run.completed_workers}/{run.total_workers}
                      </span>
                    </td>
                    <td>
                      <span class="text-xs text-base-content/50">
                        {Calendar.strftime(run.inserted_at, "%d %b %Y")}
                      </span>
                    </td>
                    <td>
                      <div class="flex items-center gap-1">
                        <%= if run.report do %>
                          <.link navigate={~p"/analyze/#{run.id}"} class="btn btn-ghost btn-xs gap-1">
                            View <.icon name="hero-arrow-right" class="w-3 h-3" />
                          </.link>
                          <%= if is_nil(run.product_id) do %>
                            <button
                              phx-click="create_product"
                              phx-value-run-id={run.id}
                              class="btn btn-primary btn-xs gap-1"
                            >
                              <.icon name="hero-plus" class="w-3 h-3" /> Add to Catalog
                            </button>
                          <% end %>
                        <% end %>
                      </div>
                    </td>
                  </tr>
                <% end %>
                <%= if Enum.empty?(@runs) do %>
                  <tr>
                    <td colspan="8" class="text-center py-12 text-base-content/40">
                      <.icon name="hero-document-magnifying-glass" class="w-10 h-10 mx-auto mb-2" />
                      <p class="text-sm">No analyses yet</p>
                      <.link navigate="/analyze" class="btn btn-primary btn-sm mt-3">
                        Start first analysis
                      </.link>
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

  defp filtered_runs(runs, ""), do: runs

  defp filtered_runs(runs, q),
    do: Enum.filter(runs, &String.contains?(String.downcase(&1.product_name), q))

  defp run_status_class("completed"), do: "badge badge-sm badge-success"
  defp run_status_class("completed_partial"), do: "badge badge-sm badge-warning"
  defp run_status_class("running"), do: "badge badge-sm badge-warning"
  defp run_status_class("failed"), do: "badge badge-sm badge-error"
  defp run_status_class(_), do: "badge badge-sm badge-ghost"

  defp score_bar_class(s) when s >= 80, do: "h-1.5 rounded-full bg-emerald-500 transition-all"
  defp score_bar_class(s) when s >= 60, do: "h-1.5 rounded-full bg-amber-500 transition-all"
  defp score_bar_class(_), do: "h-1.5 rounded-full bg-red-500 transition-all"

  defp score_text_class(s) when s >= 80, do: "text-emerald-600 dark:text-emerald-400"
  defp score_text_class(s) when s >= 60, do: "text-amber-600 dark:text-amber-400"
  defp score_text_class(_), do: "text-red-600 dark:text-red-400"

  defp recommendation_class("launch_immediately"), do: "badge badge-sm badge-success font-medium"
  defp recommendation_class("launch_later"), do: "badge badge-sm badge-info font-medium"
  defp recommendation_class("research_more"), do: "badge badge-sm badge-warning font-medium"
  defp recommendation_class("reject"), do: "badge badge-sm badge-error font-medium"
  defp recommendation_class(_), do: "badge badge-sm badge-ghost"

  defp format_recommendation("launch_immediately"), do: "✅ Launch Now"
  defp format_recommendation("launch_later"), do: "🕐 Launch Later"
  defp format_recommendation("research_more"), do: "🔍 Research More"
  defp format_recommendation("reject"), do: "❌ Reject"
  defp format_recommendation(r), do: r
end
