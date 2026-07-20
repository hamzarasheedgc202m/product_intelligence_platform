defmodule PipWeb.Live.AI.AIOutputLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Catalog
  alias Pip.AI
  alias Pip.Repo
  import Ecto.Query

  @output_types [
    {:swot_analysis, "SWOT Analysis", "hero-squares-2x2"},
    {:market_strategy, "Market Entry Strategy", "hero-rocket-launch"},
    {:pricing_strategy, "Pricing Strategy", "hero-currency-dollar"},
    {:risk_mitigation, "Risk Mitigation Plan", "hero-shield-check"}
  ]

  @impl true
  def mount(%{"id" => product_id}, _session, socket) do
    product = Catalog.get_product!(product_id)

    ai_outputs =
      from(o in Pip.AI.AIOutput,
        where: o.product_id == ^product_id,
        order_by: [desc: o.inserted_at]
      )
      |> Repo.all()

    if connected?(socket) do
      Phoenix.PubSub.subscribe(Pip.PubSub, "ai:product:#{product_id}")
    end

    {:ok,
     socket
     |> assign(:page_title, "#{product.name} — AI Insights")
     |> assign(:product, product)
     |> assign(:ai_outputs, ai_outputs)
     |> assign(:output_types, @output_types)
     |> assign(:generating, MapSet.new())}
  end

  @impl true
  def handle_event("generate", %{"type" => type}, socket) do
    output_type = String.to_existing_atom(type)
    product_id = socket.assigns.product.id
    user_id = socket.assigns.current_user.id

    case AI.enqueue_generation(product_id, output_type, user_id) do
      {:ok, _job} ->
        {:noreply,
         socket
         |> assign(:generating, MapSet.put(socket.assigns.generating, output_type))
         |> put_flash(:info, "AI generation queued. Results will appear shortly.")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, "Could not queue generation: #{inspect(reason)}")}
    end
  end

  @impl true
  def handle_info({:ai_output_ready, output}, socket) do
    updated_outputs =
      [output | Enum.reject(socket.assigns.ai_outputs, &(&1.output_type == output.output_type))]

    {:noreply,
     socket
     |> assign(:ai_outputs, updated_outputs)
     |> assign(:generating, MapSet.delete(socket.assigns.generating, output.output_type))}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="max-w-4xl space-y-6">
        <div class="flex items-center gap-3">
          <.link navigate={"/products/#{@product.id}"} class="btn btn-ghost btn-sm btn-circle">
            <.icon name="hero-arrow-left" class="w-4 h-4" />
          </.link>
          <div>
            <h1 class="text-2xl font-bold">AI Insights</h1>
            <p class="text-base-content/60 text-sm">{@product.name}</p>
          </div>
        </div>

        <div class="grid sm:grid-cols-2 gap-4">
          <%= for {type, label, icon} <- @output_types do %>
            <% existing = Enum.find(@ai_outputs, &(&1.output_type == type)) %>
            <% generating? = MapSet.member?(@generating, type) %>
            <div class="card bg-base-200 shadow-sm">
              <div class="card-body p-4">
                <div class="flex items-start justify-between">
                  <div class="flex items-center gap-2">
                    <div class="w-9 h-9 rounded-lg bg-indigo-100 dark:bg-indigo-900/30 flex items-center justify-center">
                      <.icon name={icon} class="w-5 h-5 text-indigo-600" />
                    </div>
                    <h3 class="font-semibold text-sm">{label}</h3>
                  </div>
                  <button
                    phx-click="generate"
                    phx-value-type={type}
                    disabled={generating?}
                    class="btn btn-outline btn-xs gap-1"
                  >
                    <%= if generating? do %>
                      <span class="loading loading-spinner loading-xs"></span> Generating...
                    <% else %>
                      <.icon name="hero-sparkles" class="w-3 h-3" />
                      {if existing, do: "Regenerate", else: "Generate"}
                    <% end %>
                  </button>
                </div>

                <%= if existing do %>
                  <div class="mt-3 border-t border-base-300 pt-3">
                    <div class="prose prose-sm max-w-none text-base-content">
                      <% content = existing.content %>
                      <%= cond do %>
                        <% is_map(content) && Map.has_key?(content, "strengths") -> %>
                          <%!-- SWOT format --%>
                          <div class="grid grid-cols-2 gap-2 text-xs">
                            <div class="bg-emerald-50 dark:bg-emerald-900/20 p-2 rounded">
                              <p class="font-bold text-emerald-700 dark:text-emerald-400 mb-1">
                                Strengths
                              </p>
                              <%= for s <- Map.get(content, "strengths", []) do %>
                                <p>• {s}</p>
                              <% end %>
                            </div>
                            <div class="bg-red-50 dark:bg-red-900/20 p-2 rounded">
                              <p class="font-bold text-red-700 dark:text-red-400 mb-1">Weaknesses</p>
                              <%= for s <- Map.get(content, "weaknesses", []) do %>
                                <p>• {s}</p>
                              <% end %>
                            </div>
                            <div class="bg-blue-50 dark:bg-blue-900/20 p-2 rounded">
                              <p class="font-bold text-blue-700 dark:text-blue-400 mb-1">
                                Opportunities
                              </p>
                              <%= for s <- Map.get(content, "opportunities", []) do %>
                                <p>• {s}</p>
                              <% end %>
                            </div>
                            <div class="bg-amber-50 dark:bg-amber-900/20 p-2 rounded">
                              <p class="font-bold text-amber-700 dark:text-amber-400 mb-1">Threats</p>
                              <%= for s <- Map.get(content, "threats", []) do %>
                                <p>• {s}</p>
                              <% end %>
                            </div>
                          </div>
                        <% is_map(content) -> %>
                          <pre class="text-xs bg-base-300 p-2 rounded overflow-auto"><%= Jason.encode!(content, pretty: true) %></pre>
                        <% is_binary(content) -> %>
                          <p class="text-xs">{content}</p>
                        <% true -> %>
                          <p class="text-xs text-base-content/50">Processing...</p>
                      <% end %>
                    </div>
                    <p class="text-xs text-base-content/40 mt-2">
                      Generated {Calendar.strftime(existing.inserted_at, "%b %d, %Y")} · {existing.model_version}
                    </p>
                  </div>
                <% else %>
                  <div class="mt-3 flex items-center justify-center py-6 text-base-content/30">
                    <div class="text-center">
                      <.icon name="hero-sparkles" class="w-8 h-8 mx-auto mb-1" />
                      <p class="text-xs">Click Generate to create AI insights</p>
                    </div>
                  </div>
                <% end %>
              </div>
            </div>
          <% end %>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
