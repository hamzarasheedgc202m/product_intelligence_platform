defmodule PipWeb.Live.Catalog.ProductShowLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Catalog
  alias Pip.Repo

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    product = Catalog.get_product!(id)

    profile = Repo.get_by(Pip.ProductResearch.ProductProfile, product_id: product.id)

    score =
      if profile do
        Repo.get_by(Pip.DecisionEngine.ProductScore, product_profile_id: profile.id)
      end

    workflow = Repo.get_by(Pip.DecisionEngine.ApprovalWorkflow, product_id: product.id)

    {:ok,
     socket
     |> assign(:page_title, product.name)
     |> assign(:product, product)
     |> assign(:profile, profile)
     |> assign(:score, score)
     |> assign(:workflow, workflow)}
  end

  @impl true
  def handle_event("transition", %{"status" => status}, socket) do
    new_status = String.to_existing_atom(status)

    case Catalog.transition_status(socket.assigns.product, new_status) do
      {:ok, product} ->
        {:noreply,
         socket
         |> assign(:product, product)
         |> put_flash(:info, "Status updated to #{status}.")}

      {:error, changeset} ->
        msg = changeset.errors |> Enum.map(fn {_k, {msg, _}} -> msg end) |> Enum.join(", ")
        {:noreply, put_flash(socket, :error, msg)}
    end
  end

  def handle_event("delete", _params, socket) do
    product = socket.assigns.product

    case Catalog.delete_product(product) do
      {:ok, _} ->
        {:noreply,
         socket
         |> put_flash(:info, "Product deleted.")
         |> push_navigate(to: ~p"/products")}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Cannot delete this product.")}
    end
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-6">
        <%!-- Header --%>
        <div class="flex items-start gap-4">
          <.link navigate="/products" class="btn btn-ghost btn-sm btn-circle mt-1">
            <.icon name="hero-arrow-left" class="w-4 h-4" />
          </.link>
          <div class="flex-1 min-w-0">
            <div class="flex items-center gap-3 flex-wrap">
              <h1 class="text-2xl font-bold truncate">{@product.name}</h1>
              <.status_badge status={@product.status} />
            </div>
            <p class="text-base-content/60 text-sm mt-1">
              SKU: {@product.sku || "Not set"}
              <%= if @product.brand do %>
                · Brand: {@product.brand}
              <% end %>
            </p>
          </div>
          <div class="flex gap-2 shrink-0">
            <.link navigate={"/products/#{@product.id}/edit"} class="btn btn-ghost btn-sm gap-2">
              <.icon name="hero-pencil-square" class="w-4 h-4" /> Edit
            </.link>
            <.link navigate={"/products/#{@product.id}/profile"} class="btn btn-primary btn-sm gap-2">
              <.icon name="hero-clipboard-document-list" class="w-4 h-4" /> Profile
            </.link>
          </div>
        </div>

        <%!-- Progress tabs --%>
        <div class="flex gap-1 bg-base-200 p-1 rounded-xl w-fit">
          <.tab_link href={"/products/#{@product.id}"} active={true} label="Overview" />
          <.tab_link href={"/products/#{@product.id}/profile"} label="Profile" />
          <.tab_link href={"/products/#{@product.id}/score"} label="Score" />
          <.tab_link href={"/products/#{@product.id}/approve"} label="Approval" />
          <.tab_link href={"/products/#{@product.id}/ai"} label="AI Insights" />
        </div>

        <div class="grid lg:grid-cols-3 gap-6">
          <%!-- Main info --%>
          <div class="lg:col-span-2 space-y-4">
            <div class="card bg-base-200 shadow-sm">
              <div class="card-body p-5 space-y-4">
                <h2 class="font-semibold border-b border-base-300 pb-2">Product Details</h2>
                <dl class="grid sm:grid-cols-2 gap-3">
                  <.detail_field label="Name" value={@product.name} />
                  <.detail_field label="Arabic Name" value={@product.name_ar} />
                  <.detail_field label="Brand" value={@product.brand} />
                  <.detail_field label="SKU" value={@product.sku} />
                  <.detail_field label="Barcode" value={@product.barcode} />
                  <.detail_field
                    label="Product Type"
                    value={@product.product_type && to_string(@product.product_type)}
                  />
                  <.detail_field label="Origin" value={@product.origin_country} />
                </dl>

                <%= if @product.description do %>
                  <div class="border-t border-base-300 pt-3">
                    <p class="text-xs font-medium text-base-content/50 mb-1">Description</p>
                    <p class="text-sm">{@product.description}</p>
                  </div>
                <% end %>
              </div>
            </div>

            <%!-- Profile completion --%>
            <div class="card bg-base-200 shadow-sm">
              <div class="card-body p-5">
                <div class="flex items-center justify-between mb-3">
                  <h2 class="font-semibold">Profile Completion</h2>
                  <.link navigate={"/products/#{@product.id}/profile"} class="btn btn-ghost btn-xs">
                    Fill profile →
                  </.link>
                </div>
                <% pct = (@profile && @profile.completion_percentage) || 0 %>
                <div class="flex items-center gap-3">
                  <div class="flex-1">
                    <div class="w-full bg-base-300 rounded-full h-2">
                      <div
                        class="h-2 rounded-full bg-gradient-to-r from-indigo-500 to-purple-500 transition-all"
                        style={"width: #{pct}%"}
                      />
                    </div>
                  </div>
                  <span class="text-sm font-bold tabular-nums">{pct}%</span>
                </div>
                <p class="text-xs text-base-content/50 mt-1">
                  {if pct >= 100,
                    do: "Profile complete ✓",
                    else: "#{round(14 * pct / 100)} of 14 sections complete"}
                </p>
              </div>
            </div>
          </div>

          <%!-- Sidebar --%>
          <div class="space-y-4">
            <%!-- Score card --%>
            <div class="card bg-base-200 shadow-sm">
              <div class="card-body p-4">
                <h2 class="font-semibold mb-3">Decision Score</h2>
                <%= if @score do %>
                  <div class="text-center">
                    <div class={"text-5xl font-black #{score_color(@score.final_score)}"}>
                      {round(@score.final_score)}
                    </div>
                    <div class="text-xs text-base-content/50 mt-1">out of 100</div>
                    <div class={"badge mt-2 #{recommendation_badge(@score.recommendation)}"}>
                      {@score.recommendation}
                    </div>
                  </div>
                <% else %>
                  <div class="text-center py-4 text-base-content/40">
                    <.icon name="hero-chart-bar" class="w-8 h-8 mx-auto mb-1" />
                    <p class="text-xs">Score not calculated yet</p>
                    <.link
                      navigate={"/products/#{@product.id}/score"}
                      class="btn btn-ghost btn-xs mt-2"
                    >
                      Calculate
                    </.link>
                  </div>
                <% end %>
              </div>
            </div>

            <%!-- Status transitions --%>
            <div class="card bg-base-200 shadow-sm">
              <div class="card-body p-4">
                <h2 class="font-semibold mb-3">Status Transitions</h2>
                <div class="space-y-2">
                  <%= for {label, status} <- available_transitions(@product.status) do %>
                    <button
                      phx-click="transition"
                      phx-value-status={status}
                      class="btn btn-outline btn-sm w-full justify-start gap-2"
                    >
                      <.icon name="hero-arrow-right-circle" class="w-4 h-4" />
                      {label}
                    </button>
                  <% end %>
                </div>
              </div>
            </div>

            <%!-- Danger zone --%>
            <div class="card bg-base-200 shadow-sm border border-error/20">
              <div class="card-body p-4">
                <h2 class="font-semibold text-error mb-3">Danger Zone</h2>
                <button
                  phx-click="delete"
                  phx-confirm="Are you sure you want to delete this product?"
                  class="btn btn-outline btn-error btn-sm w-full justify-start gap-2"
                >
                  <.icon name="hero-trash" class="w-4 h-4" /> Delete Product
                </button>
              </div>
            </div>
          </div>
        </div>
      </div>
    </Layouts.app>
    """
  end

  defp available_transitions(:draft), do: [{"Start Research", "under_research"}]
  defp available_transitions(:under_research), do: [{"Begin Profiling", "profiling"}]
  defp available_transitions(:profiling), do: [{"Start Scoring", "scoring"}]
  defp available_transitions(:scoring), do: [{"Submit for Approval", "pending_approval"}]

  defp available_transitions(:pending_approval),
    do: [{"Approve", "approved"}, {"Reject", "rejected"}]

  defp available_transitions(:approved), do: [{"Sync to ERP", "erp_synced"}]
  defp available_transitions(_), do: []

  defp score_color(score) when score >= 70, do: "text-emerald-500"
  defp score_color(score) when score >= 50, do: "text-amber-500"
  defp score_color(_), do: "text-red-500"

  defp recommendation_badge(:recommend), do: "badge-success"
  defp recommendation_badge(:conditional_recommend), do: "badge-warning"
  defp recommendation_badge(_), do: "badge-error"

  attr :label, :string, required: true
  attr :value, :any, default: nil

  defp detail_field(assigns) do
    ~H"""
    <div>
      <dt class="text-xs font-medium text-base-content/50">{@label}</dt>
      <dd class="text-sm mt-0.5">{@value || "—"}</dd>
    </div>
    """
  end

  attr :href, :string, required: true
  attr :label, :string, required: true
  attr :active, :boolean, default: false

  defp tab_link(assigns) do
    ~H"""
    <.link
      navigate={@href}
      class={"px-3 py-1.5 rounded-lg text-sm font-medium transition-colors #{if @active, do: "bg-base-100 shadow-sm text-base-content", else: "text-base-content/60 hover:text-base-content"}"}
    >
      {@label}
    </.link>
    """
  end

  attr :status, :atom, required: true

  defp status_badge(assigns) do
    {label, cls} =
      case assigns.status do
        :draft -> {"Draft", "badge-ghost"}
        :under_research -> {"Research", "badge-info"}
        :profiling -> {"Profiling", "badge-info"}
        :scoring -> {"Scoring", "badge-info"}
        :pending_approval -> {"Approval", "badge-warning"}
        :approved -> {"Approved", "badge-success"}
        :rejected -> {"Rejected", "badge-error"}
        :erp_synced -> {"Synced", "badge-success"}
        :on_hold -> {"On Hold", "badge-warning"}
        :archived -> {"Archived", "badge-ghost"}
        _ -> {"Unknown", "badge-ghost"}
      end

    assigns = assign(assigns, label: label, cls: cls)

    ~H"""
    <span class={"badge #{@cls}"}>{@label}</span>
    """
  end
end
