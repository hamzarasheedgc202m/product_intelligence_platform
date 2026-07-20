defmodule PipWeb.Live.Market.SupplierLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.MarketResearch.Supplier
  alias Pip.Repo
  import Ecto.Query, only: [from: 2]

  @impl true
  def mount(%{"id" => id}, _session, socket) do
    supplier = Repo.get(Supplier, id)

    listings =
      Repo.all(
        from l in Pip.MarketResearch.NormalizedMarketListing,
          where: l.supplier_id == ^id,
          limit: 200
      )

    {:ok,
     socket
     |> assign(:supplier, supplier)
     |> assign(:listings, listings)
     |> assign(:page_title, "Supplier: #{supplier && supplier.name}")}
  end

  def mount(_params, _session, socket), do: {:ok, socket}

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="card p-6">
        <h2 class="text-xl font-bold">{(@supplier && @supplier.name) || "Supplier"}</h2>
        <p class="text-sm text-base-content/60">
          {(@supplier && @supplier.website) || "Website unknown"}
        </p>
        <div class="mt-4">
          <h3 class="font-semibold">Listings</h3>
          <ul class="mt-2">
            <%= for l <- @listings do %>
              <li class="py-2">
                <a href={l.url} target="_blank" class="text-sm text-primary font-medium">{l.title}</a>
                <div class="text-xs text-base-content/60">
                  Price: {(l.price_cents && Integer.to_string(l.price_cents)) || "N/A"}
                </div>
              </li>
            <% end %>
          </ul>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
