defmodule PipWeb.Live.Catalog.ProductListLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Catalog
  alias Pip.Repo
  import Ecto.Query

  @per_page 20

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Products")
     |> assign(:search, "")
     |> assign(:status_filter, nil)
     |> assign(:page, 1)
     |> assign(:statuses, all_statuses())
     |> load_products()}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    status = params["status"] && String.to_existing_atom(params["status"])

    {:noreply,
     socket
     |> assign(:search, params["q"] || "")
     |> assign(:status_filter, status)
     |> assign(:page, String.to_integer(params["page"] || "1"))
     |> load_products()}
  end

  @impl true
  def handle_event("search", %{"q" => q}, socket) do
    {:noreply,
     socket
     |> assign(:search, q)
     |> assign(:page, 1)
     |> load_products()}
  end

  def handle_event("filter_status", %{"status" => status}, socket) do
    status_atom = if status == "", do: nil, else: String.to_existing_atom(status)

    {:noreply,
     socket
     |> assign(:status_filter, status_atom)
     |> assign(:page, 1)
     |> load_products()}
  end

  def handle_event("page", %{"page" => page}, socket) do
    page = String.to_integer(page)

    {:noreply,
     socket
     |> assign(:page, page)
     |> load_products()}
  end

  def handle_event("delete", %{"id" => id}, socket) do
    product = Catalog.get_product!(id)

    case Catalog.delete_product(product) do
      {:ok, _} ->
        {:noreply,
         socket
         |> put_flash(:info, "Product deleted.")
         |> load_products()}

      {:error, _} ->
        {:noreply, put_flash(socket, :error, "Cannot delete this product.")}
    end
  end

  defp load_products(socket) do
    page = socket.assigns.page
    offset = (page - 1) * @per_page

    base =
      from p in Pip.Catalog.Product,
        preload: [:category],
        order_by: [desc: p.inserted_at]

    base =
      case String.trim(socket.assigns.search || "") do
        "" ->
          base

        q ->
          term = "%#{q}%"

          from p in base,
            where:
              ilike(p.name, ^term) or
                ilike(p.sku, ^term) or
                ilike(p.brand, ^term)
      end

    base =
      if socket.assigns.status_filter do
        from p in base, where: p.status == ^socket.assigns.status_filter
      else
        base
      end

    total = Repo.aggregate(base, :count)

    products =
      base
      |> limit(@per_page)
      |> offset(^offset)
      |> Repo.all()

    socket
    |> assign(:products, products)
    |> assign(:total, total)
    |> assign(:total_pages, max(ceil(total / @per_page), 1))
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-5">
        <%!-- Header --%>
        <div class="flex items-center justify-between">
          <div>
            <h1 class="text-2xl font-bold">Products</h1>
            <p class="text-base-content/60 text-sm">{@total} total products</p>
          </div>
          <.link navigate="/analyze" class="btn btn-primary btn-sm gap-2">
            <.icon name="hero-sparkles" class="w-4 h-4" /> Analyze Product
          </.link>
        </div>

        <%!-- Filters --%>
        <div class="flex flex-col sm:flex-row gap-3">
          <div class="form-control flex-1">
            <.form for={%{}} phx-change="search" id="product-search-form">
              <input
                type="text"
                placeholder="Search by name, SKU, or brand…"
                value={@search}
                name="q"
                phx-debounce="300"
                class="input input-bordered input-sm w-full"
              />
            </.form>
          </div>
          <select class="select select-bordered select-sm" phx-change="filter_status" name="status">
            <option value="">All statuses</option>
            <%= for s <- @statuses do %>
              <option value={s} selected={@status_filter == s}>
                {s |> to_string() |> String.replace("_", " ") |> String.capitalize()}
              </option>
            <% end %>
          </select>
        </div>

        <%!-- Table --%>
        <div class="card bg-base-200 shadow-sm overflow-hidden">
          <div class="overflow-x-auto">
            <table class="table table-sm w-full">
              <thead>
                <tr class="border-b border-base-300">
                  <th>Product</th>
                  <th>SKU</th>
                  <th>Category</th>
                  <th>Status</th>
                  <th>Added</th>
                  <th class="text-right">Actions</th>
                </tr>
              </thead>
              <tbody>
                <%= for product <- @products do %>
                  <tr class="hover border-b border-base-300/50">
                    <td>
                      <.link
                        navigate={"/products/#{product.id}"}
                        class="font-medium hover:text-indigo-600 transition-colors"
                      >
                        {product.name}
                      </.link>
                      <%= if product.brand do %>
                        <p class="text-xs text-base-content/50">{product.brand}</p>
                      <% end %>
                    </td>
                    <td class="font-mono text-xs">{product.sku || "—"}</td>
                    <td class="text-sm">{(product.category && product.category.name) || "—"}</td>
                    <td><.status_badge status={product.status} /></td>
                    <td class="text-xs text-base-content/50">
                      {Calendar.strftime(product.inserted_at, "%b %d, %Y")}
                    </td>
                    <td class="text-right">
                      <div class="flex items-center justify-end gap-1">
                        <.link
                          navigate={"/products/#{product.id}"}
                          class="btn btn-ghost btn-xs"
                          title="View"
                        >
                          <.icon name="hero-eye" class="w-3.5 h-3.5" />
                        </.link>
                        <.link
                          navigate={"/products/#{product.id}/edit"}
                          class="btn btn-ghost btn-xs"
                          title="Edit"
                        >
                          <.icon name="hero-pencil-square" class="w-3.5 h-3.5" />
                        </.link>
                        <.link
                          navigate={"/products/#{product.id}/profile"}
                          class="btn btn-ghost btn-xs"
                          title="Profile"
                        >
                          <.icon name="hero-clipboard-document-list" class="w-3.5 h-3.5" />
                        </.link>
                      </div>
                    </td>
                  </tr>
                <% end %>
                <%= if Enum.empty?(@products) do %>
                  <tr>
                    <td colspan="6" class="text-center py-12 text-base-content/40">
                      <.icon name="hero-cube" class="w-10 h-10 mx-auto mb-2" />
                      <p>No products found</p>
                      <%= if @search != "" or @status_filter do %>
                        <button phx-click="search" phx-value-q="" class="btn btn-ghost btn-sm mt-2">
                          Clear filters
                        </button>
                      <% else %>
                        <.link navigate="/analyze" class="btn btn-primary btn-sm mt-3">
                          Analyze your first product
                        </.link>
                      <% end %>
                    </td>
                  </tr>
                <% end %>
              </tbody>
            </table>
          </div>

          <%!-- Pagination --%>
          <%= if @total_pages > 1 do %>
            <div class="flex items-center justify-between px-4 py-3 border-t border-base-300">
              <p class="text-sm text-base-content/60">
                Page {@page} of {@total_pages}
              </p>
              <div class="join">
                <button
                  class="join-item btn btn-sm"
                  disabled={@page <= 1}
                  phx-click="page"
                  phx-value-page={@page - 1}
                >
                  «
                </button>
                <button
                  class="join-item btn btn-sm"
                  disabled={@page >= @total_pages}
                  phx-click="page"
                  phx-value-page={@page + 1}
                >
                  »
                </button>
              </div>
            </div>
          <% end %>
        </div>
      </div>
    </Layouts.app>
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
    <span class={"badge badge-sm #{@cls}"}>{@label}</span>
    """
  end

  defp all_statuses do
    ~w(draft under_research profiling scoring pending_approval approved rejected erp_synced on_hold archived)a
  end
end
