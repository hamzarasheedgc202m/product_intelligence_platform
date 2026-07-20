defmodule PipWeb.Live.Market.ListingsLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.MarketResearch.Search
  alias Pip.MarketResearch.Dedupe

  @impl true
  def mount(_params, _session, socket) do
    {:ok,
     socket
     |> assign(:page_title, "Live Market Listings")
     |> assign(:product_name, "")
     |> assign(:save_pages, false)
     |> assign(:save_normalized, false)
     |> assign(:loading, false)
     |> assign(:results, [])
     |> assign(:error, nil)}
  end

  @impl true
  def handle_event(
        "search",
        %{"product_name" => raw, "save_pages" => save, "save_normalized" => save_norm},
        socket
      ) do
    product_name = String.trim(raw || "")
    save_pages = save in ["true", "on", "1", true]
    save_normalized = save_norm in ["true", "on", "1", true]

    cond do
      product_name == "" ->
        {:noreply, assign(socket, :error, "Please enter a product name")}

      true ->
        send(self(), {:do_search, product_name, save_pages, save_normalized})

        {:noreply,
         assign(socket,
           loading: true,
           error: nil,
           product_name: product_name,
           save_normalized: save_normalized
         )}
    end
  end

  def handle_event("toggle_save", %{"value" => val}, socket) do
    {:noreply, assign(socket, :save_pages, val in ["true", "on", "1", true])}
  end

  def handle_event("run_dedupe", _params, socket) do
    case Dedupe.enqueue() do
      {:ok, _job} ->
        {:noreply, put_flash(socket, :info, "Supplier dedupe job enqueued")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, "Failed to enqueue dedupe: #{inspect(reason)}")}
    end
  end

  @impl true
  def handle_info({:do_search, product_name, save_pages, save_normalized}, socket) do
    queries = Search.build_query_variants(product_name)

    opts = [save_pages: save_pages, save_normalized: save_normalized, product_name: product_name]

    result = Search.multi_search(queries, opts)

    error_msg =
      if result.results == [] do
        "No results found for \"#{product_name}\". Check your search term or try again."
      else
        nil
      end

    {:noreply,
     socket
     |> assign(:loading, false)
     |> assign(:results, result.results)
     |> assign(:error, error_msg)}
  rescue
    e ->
      {:noreply, assign(socket, loading: false, error: "Search failed: #{inspect(e)}")}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="min-h-[calc(100vh-9rem)]">
        <div class="flex items-center justify-between mb-6">
          <div class="flex items-center gap-3">
            <div class="w-10 h-10 rounded-xl bg-gradient-to-br from-green-400 to-emerald-600 flex items-center justify-center shadow-lg">
              <.icon name="hero-magnifying-glass" class="w-5 h-5 text-white" />
            </div>
            <div>
              <h1 class="text-2xl font-bold">Live Market Listings</h1>
              <p class="text-xs text-base-content/50 mt-0.5">
                Aggregated search results from configured providers
              </p>
            </div>
          </div>
        </div>

        <div class="card p-6 mb-6">
          <.form for={%{}} phx-submit="search">
            <div class="flex gap-3">
              <input
                type="text"
                name="product_name"
                value={@product_name}
                placeholder="e.g. Pumpkin Seeds"
                class="input input-bordered flex-1"
              />
              <button type="submit" class="btn btn-primary">Search</button>
              <button type="button" phx-click="run_dedupe" class="btn btn-outline ml-2">
                Run Supplier Dedup
              </button>
            </div>
            <div class="flex items-center gap-3 mt-3">
              <input
                type="checkbox"
                id="save_pages"
                name="save_pages"
                value={@save_pages}
                phx-change="toggle_save"
              />
              <label for="save_pages" class="text-sm">Save fetched pages for deeper analysis</label>
              <input
                type="checkbox"
                id="save_normalized"
                name="save_normalized"
                value={@save_normalized}
                class="ml-4"
              />
              <label for="save_normalized" class="text-sm">Save normalized listings to DB</label>
            </div>
          </.form>
        </div>

        <%= if @loading do %>
          <div class="alert alert-info">Searching… this may take a few seconds</div>
        <% end %>

        <%= if @error do %>
          <div class="alert alert-error mt-3">{@error}</div>
        <% end %>

        <%= if @results != [] do %>
          <div class="flex items-center justify-between mb-3">
            <h2 class="text-sm font-semibold text-base-content/60">
              {length(@results)} results found
            </h2>
          </div>
        <% end %>

        <div class="grid grid-cols-1 gap-4">
          <%= for res <- @results do %>
            <div class="card p-4 border border-base-300 bg-base-200/50">
              <div class="flex items-start justify-between gap-3">
                <div class="flex-1 min-w-0">
                  <%= if Map.get(res, :supplier_id) do %>
                    <.link
                      navigate={~p"/market/suppliers/#{res.supplier_id}"}
                      class="text-sm font-semibold text-primary hover:underline"
                    >
                      {res.title || res.url}
                    </.link>
                  <% else %>
                    <a
                      href={res.url}
                      target="_blank"
                      rel="noopener noreferrer"
                      class="text-sm font-semibold text-primary hover:underline break-all"
                    >
                      {res.title || res.url}
                    </a>
                  <% end %>
                  <%= if res.snippet != "" and res.snippet do %>
                    <p class="text-xs text-base-content/60 mt-1.5 line-clamp-2">{res.snippet}</p>
                  <% end %>
                  <div class="flex flex-wrap items-center gap-2 mt-2">
                    <span class="badge badge-xs badge-outline">
                      Score: {Float.round(res.score || 0.0, 2)}
                    </span>
                    <%= if res.providers != [] and res.providers do %>
                      <span class="badge badge-xs badge-ghost">
                        {res.providers |> Enum.uniq() |> Enum.join(", ")}
                      </span>
                    <% end %>
                    <%= if res.price_text do %>
                      <span class="badge badge-xs badge-success">{res.price_text}</span>
                    <% end %>
                    <%= if res.positions != [] and res.positions do %>
                      <span class="text-xs text-base-content/40">
                        {length(res.positions)} position(s)
                      </span>
                    <% end %>
                  </div>
                </div>
              </div>
              <%= if res.local_path do %>
                <div class="mt-2 pt-2 border-t border-base-300/50">
                  <p class="text-xs text-base-content/40 break-all">
                    Saved: {res.local_path}
                  </p>
                </div>
              <% end %>
            </div>
          <% end %>

          <%= if @results == [] and not @loading do %>
            <div class="text-center py-12 text-base-content/40">
              <.icon name="hero-magnifying-glass" class="w-10 h-10 mx-auto mb-2" />
              <p class="text-sm">Enter a product name to search Pakistan market</p>
            </div>
          <% end %>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
