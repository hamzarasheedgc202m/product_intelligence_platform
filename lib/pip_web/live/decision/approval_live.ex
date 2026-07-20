defmodule PipWeb.Live.Decision.ApprovalLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Catalog
  alias Pip.DecisionEngine
  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(%{"id" => product_id}, _session, socket) do
    product = Catalog.get_product!(product_id)

    workflow =
      from(w in Pip.DecisionEngine.ApprovalWorkflow,
        where: w.product_id == ^product_id,
        preload: [:stages, :comments]
      )
      |> Repo.one()

    {:ok,
     socket
     |> assign(:page_title, "#{product.name} — Approval")
     |> assign(:product, product)
     |> assign(:workflow, workflow)
     |> assign(:comment, "")
     |> assign(:decision, nil)}
  end

  @impl true
  def handle_event("start_workflow", _params, socket) do
    case DecisionEngine.start_approval_workflow(
           socket.assigns.product.id,
           socket.assigns.current_user.id
         ) do
      {:ok, workflow} ->
        {:noreply,
         socket
         |> assign(:workflow, Repo.preload(workflow, [:stages, :comments]))
         |> put_flash(:info, "Approval workflow started.")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, inspect(reason))}
    end
  end

  def handle_event("approve_stage", %{"stage" => stage_num}, socket) do
    stage_num = String.to_integer(stage_num)
    user_id = socket.assigns.current_user.id
    comment = socket.assigns.comment

    case DecisionEngine.advance_approval(socket.assigns.workflow.id, :approved, user_id, comment) do
      {:ok, workflow} ->
        {:noreply,
         socket
         |> assign(:workflow, Repo.preload(workflow, [:stages, :comments]))
         |> assign(:comment, "")
         |> put_flash(:info, "Stage #{stage_num} approved.")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, inspect(reason))}
    end
  end

  def handle_event("reject_stage", _params, socket) do
    user_id = socket.assigns.current_user.id
    comment = socket.assigns.comment

    case DecisionEngine.advance_approval(socket.assigns.workflow.id, :rejected, user_id, comment) do
      {:ok, workflow} ->
        {:noreply,
         socket
         |> assign(:workflow, Repo.preload(workflow, [:stages, :comments]))
         |> assign(:comment, "")
         |> put_flash(:info, "Product rejected.")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, inspect(reason))}
    end
  end

  def handle_event("update_comment", %{"comment" => comment}, socket) do
    {:noreply, assign(socket, :comment, comment)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-3xl space-y-6">
        <div class="flex items-center gap-3">
          <.link navigate={"/products/#{@product.id}"} class="btn btn-ghost btn-sm btn-circle">
            <.icon name="hero-arrow-left" class="w-4 h-4" />
          </.link>
          <div>
            <h1 class="text-2xl font-bold">Approval Workflow</h1>
            <p class="text-base-content/60 text-sm">{@product.name}</p>
          </div>
        </div>

        <%= if @workflow do %>
          <%!-- Stage indicators --%>
          <div class="flex items-center gap-2">
            <%= for stage_num <- 1..3 do %>
              <% stage = Enum.find(@workflow.stages, &(&1.stage_number == stage_num)) %>
              <div class="flex items-center gap-2">
                <div class={"w-10 h-10 rounded-full flex items-center justify-center font-bold text-sm #{stage_class(stage)}"}>
                  <%= if stage && stage.status == :approved do %>
                    <.icon name="hero-check" class="w-5 h-5" />
                  <% else %>
                    {stage_num}
                  <% end %>
                </div>
                <div>
                  <p class="text-sm font-medium">Stage {stage_num}</p>
                  <p class="text-xs text-base-content/50">
                    {(stage && stage.approver_role) || stage_role(stage_num)}
                  </p>
                </div>
                <%= if stage_num < 3 do %>
                  <div class="flex-1 h-0.5 bg-base-300 mx-2 min-w-8" />
                <% end %>
              </div>
            <% end %>
          </div>

          <%!-- Current stage action --%>
          <%= if @workflow.status == :pending do %>
            <div class="card bg-amber-50 dark:bg-amber-900/20 border border-amber-200 dark:border-amber-800 shadow-sm">
              <div class="card-body p-5">
                <h2 class="font-semibold text-amber-800 dark:text-amber-200">
                  Awaiting Stage {@workflow.current_stage} Approval
                </h2>
                <div class="form-control mt-3">
                  <label class="label"><span class="label-text">Decision Comment</span></label>
                  <textarea
                    class="textarea textarea-bordered w-full"
                    rows="3"
                    placeholder="Add your comments or feedback..."
                    phx-change="update_comment"
                    phx-value-comment={@comment}
                  ><%= @comment %></textarea>
                </div>
                <div class="flex gap-3 mt-3">
                  <button
                    phx-click="approve_stage"
                    phx-value-stage={@workflow.current_stage}
                    class="btn btn-success btn-sm gap-2"
                  >
                    <.icon name="hero-check-circle" class="w-4 h-4" /> Approve
                  </button>
                  <button
                    phx-click="reject_stage"
                    class="btn btn-error btn-sm gap-2"
                  >
                    <.icon name="hero-x-circle" class="w-4 h-4" /> Reject
                  </button>
                </div>
              </div>
            </div>
          <% end %>

          <%= if @workflow.status == :approved do %>
            <div class="alert alert-success">
              <.icon name="hero-check-circle" class="w-5 h-5" />
              Product fully approved and ready for ERP sync!
            </div>
          <% end %>

          <%= if @workflow.status == :rejected do %>
            <div class="alert alert-error">
              <.icon name="hero-x-circle" class="w-5 h-5" />
              Product rejected. Review feedback and revise.
            </div>
          <% end %>

          <%!-- Comment history --%>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-5">
              <h2 class="font-semibold mb-3">Decision History</h2>
              <%= if Enum.empty?(@workflow.comments) do %>
                <p class="text-base-content/40 text-sm">No comments yet.</p>
              <% else %>
                <div class="space-y-3">
                  <%= for comment <- @workflow.comments do %>
                    <div class="flex gap-3">
                      <div class="w-8 h-8 rounded-full bg-indigo-100 dark:bg-indigo-900 flex items-center justify-center shrink-0">
                        <.icon name="hero-user" class="w-4 h-4 text-indigo-600" />
                      </div>
                      <div class="flex-1">
                        <div class="flex items-center gap-2">
                          <span class={"badge badge-sm #{if comment.decision == :approved, do: "badge-success", else: "badge-error"}"}>
                            {comment.decision}
                          </span>
                          <span class="text-xs text-base-content/50">
                            Stage {comment.stage_number}
                          </span>
                        </div>
                        <p class="text-sm mt-1">{comment.comment}</p>
                      </div>
                    </div>
                  <% end %>
                </div>
              <% end %>
            </div>
          </div>
        <% else %>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body items-center text-center py-10">
              <.icon name="hero-clock" class="w-14 h-14 text-base-content/30 mb-3" />
              <h2 class="text-xl font-bold mb-2">No Workflow Started</h2>
              <p class="text-base-content/60 mb-5">
                Start the 3-stage approval workflow for this product.
              </p>
              <button phx-click="start_workflow" class="btn btn-primary gap-2">
                <.icon name="hero-play" class="w-4 h-4" /> Start Approval Workflow
              </button>
            </div>
          </div>
        <% end %>
      </div>
    </Layouts.app>
    """
  end

  defp stage_class(nil), do: "bg-base-300 text-base-content/50"
  defp stage_class(%{status: :approved}), do: "bg-emerald-500 text-white"
  defp stage_class(%{status: :rejected}), do: "bg-red-500 text-white"
  defp stage_class(%{status: :pending}), do: "bg-amber-500 text-white"
  defp stage_class(_), do: "bg-base-300 text-base-content/50"

  defp stage_role(1), do: "Department Head"
  defp stage_role(2), do: "Senior Management"
  defp stage_role(3), do: "C-Level Executive"
  defp stage_role(_), do: "—"
end
