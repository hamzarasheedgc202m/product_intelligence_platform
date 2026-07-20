defmodule PipWeb.Live.Decision.ApprovalQueueLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(_params, _session, socket) do
    workflows =
      from(w in Pip.DecisionEngine.ApprovalWorkflow,
        where: w.status == :pending,
        order_by: [asc: w.inserted_at],
        preload: [:product]
      )
      |> Repo.all()

    {:ok,
     socket
     |> assign(:page_title, "Approval Queue")
     |> assign(:workflows, workflows)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-5">
        <div class="flex items-center justify-between">
          <div>
            <h1 class="text-2xl font-bold">Approval Queue</h1>
            <p class="text-base-content/60 text-sm">{length(@workflows)} items awaiting approval</p>
          </div>
        </div>

        <%= if Enum.empty?(@workflows) do %>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body items-center text-center py-12">
              <.icon name="hero-check-circle" class="w-14 h-14 text-emerald-500 mb-3" />
              <h2 class="text-xl font-bold">All clear!</h2>
              <p class="text-base-content/60">No products pending approval.</p>
            </div>
          </div>
        <% else %>
          <div class="space-y-3">
            <%= for workflow <- @workflows do %>
              <div class="card bg-base-200 shadow-sm hover:shadow-md transition-shadow">
                <div class="card-body p-4">
                  <div class="flex items-center gap-4">
                    <div class="w-10 h-10 rounded-xl bg-amber-100 dark:bg-amber-900/30 flex items-center justify-center shrink-0">
                      <.icon name="hero-clock" class="w-5 h-5 text-amber-600" />
                    </div>
                    <div class="flex-1 min-w-0">
                      <p class="font-semibold truncate">
                        {workflow.product && workflow.product.name}
                      </p>
                      <p class="text-xs text-base-content/50">
                        Stage {workflow.current_stage} of 3 ·
                        Submitted {Calendar.strftime(workflow.inserted_at, "%b %d, %Y")}
                      </p>
                    </div>
                    <.link
                      navigate={"/products/#{workflow.product_id}/approve"}
                      class="btn btn-primary btn-sm gap-2"
                    >
                      <.icon name="hero-arrow-right" class="w-4 h-4" /> Review
                    </.link>
                  </div>
                </div>
              </div>
            <% end %>
          </div>
        <% end %>
      </div>
    </Layouts.app>
    """
  end
end
