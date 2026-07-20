defmodule PipWeb.Live.Decision.ScoreLive do
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Catalog
  alias Pip.DecisionEngine
  alias Pip.Repo
  import Ecto.Query

  @impl true
  def mount(%{"id" => product_id}, _session, socket) do
    product = Catalog.get_product!(product_id)

    profile = Repo.get_by(Pip.ProductResearch.ProductProfile, product_id: product_id)

    score =
      if profile do
        Repo.get_by(Pip.DecisionEngine.ProductScore, product_profile_id: profile.id)
      end

    weight_config =
      Repo.one(
        from c in Pip.DecisionEngine.ScoreWeightConfig, where: c.is_active == true, limit: 1
      ) ||
        %Pip.DecisionEngine.ScoreWeightConfig{
          market_potential: Decimal.new("0.15"),
          financial_viability: Decimal.new("0.15"),
          supplier_reliability: Decimal.new("0.12"),
          regulatory_compliance: Decimal.new("0.12"),
          profit_margin: Decimal.new("0.12"),
          demand_confidence: Decimal.new("0.10"),
          storage_feasibility: Decimal.new("0.08"),
          brand_fit: Decimal.new("0.08"),
          risk_level: Decimal.new("0.05"),
          time_to_market: Decimal.new("0.02"),
          sustainability: Decimal.new("0.01")
        }

    {:ok,
     socket
     |> assign(:page_title, "#{product.name} — Score")
     |> assign(:product, product)
     |> assign(:score, score)
     |> assign(:weight_config, weight_config)
     |> assign(:calculating, false)}
  end

  @impl true
  def handle_event("calculate_score", _params, socket) do
    case DecisionEngine.calculate_and_store_score(
           socket.assigns.product.id,
           socket.assigns.current_user.id
         ) do
      {:ok, score} ->
        {:noreply,
         socket
         |> assign(:score, score)
         |> put_flash(:info, "Score calculated: #{round(score.final_score)}/100")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, "Could not calculate score: #{inspect(reason)}")}
    end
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
            <h1 class="text-2xl font-bold">Decision Score</h1>
            <p class="text-base-content/60 text-sm">{@product.name}</p>
          </div>
        </div>

        <%= if @score do %>
          <%!-- Score hero --%>
          <div class="card bg-gradient-to-br from-indigo-600 via-purple-600 to-blue-700 text-white shadow-xl">
            <div class="card-body p-6">
              <div class="flex items-center justify-between">
                <div>
                  <p class="text-indigo-100 text-sm">Final Weighted Score</p>
                  <p class="text-7xl font-black mt-1">{round(@score.final_score)}</p>
                  <p class="text-indigo-200 text-sm">out of 100</p>
                </div>
                <div class="text-right">
                  <div class={"badge badge-lg #{recommendation_badge(@score.recommendation)} text-base font-bold px-4 py-3"}>
                    {String.upcase(to_string(@score.recommendation) |> String.replace("_", " "))}
                  </div>
                  <p class="text-indigo-200 text-xs mt-2">AI Recommendation</p>
                </div>
              </div>
            </div>
          </div>

          <%!-- Dimension breakdown --%>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body p-5">
              <h2 class="font-semibold mb-4">11-Dimension Breakdown</h2>
              <div class="space-y-3">
                <%= for {field, label} <- score_dimensions() do %>
                  <% raw_score = Map.get(@score, field) %>
                  <% score_val = if raw_score, do: Decimal.to_float(raw_score), else: 0.0 %>
                  <div>
                    <div class="flex justify-between text-sm mb-1">
                      <span class="font-medium">{label}</span>
                      <span class={"font-bold tabular-nums #{score_color(score_val)}"}>
                        {round(score_val)}
                      </span>
                    </div>
                    <div class="w-full bg-base-300 rounded-full h-2">
                      <div
                        class={"h-2 rounded-full transition-all #{score_bar_color(score_val)}"}
                        style={"width: #{score_val}%"}
                      />
                    </div>
                  </div>
                <% end %>
              </div>
            </div>
          </div>

          <%!-- Recalculate --%>
          <div class="flex gap-3">
            <button phx-click="calculate_score" class="btn btn-outline btn-sm gap-2">
              <.icon name="hero-arrow-path" class="w-4 h-4" /> Recalculate
            </button>
            <%= if @score.final_score >= 60 do %>
              <.link
                navigate={"/products/#{@product.id}/approve"}
                class="btn btn-primary btn-sm gap-2"
              >
                <.icon name="hero-check-circle" class="w-4 h-4" /> Submit for Approval
              </.link>
            <% end %>
          </div>
        <% else %>
          <%!-- No score yet --%>
          <div class="card bg-base-200 shadow-sm">
            <div class="card-body items-center text-center py-12">
              <.icon name="hero-chart-bar" class="w-16 h-16 text-base-content/30 mb-3" />
              <h2 class="text-xl font-bold mb-2">No Score Calculated Yet</h2>
              <p class="text-base-content/60 mb-6 max-w-sm">
                Complete the product profile (14 sections) before calculating the score.
                The algorithm evaluates 11 dimensions weighted by your admin configuration.
              </p>
              <div class="flex gap-3">
                <.link navigate={"/products/#{@product.id}/profile"} class="btn btn-ghost btn-sm">
                  Complete Profile First
                </.link>
                <button phx-click="calculate_score" class="btn btn-primary gap-2">
                  <.icon name="hero-calculator" class="w-4 h-4" /> Calculate Score Now
                </button>
              </div>
            </div>
          </div>
        <% end %>
      </div>
    </Layouts.app>
    """
  end

  defp score_dimensions do
    [
      {:market_potential, "Market Potential"},
      {:financial_viability, "Financial Viability"},
      {:supplier_reliability, "Supplier Reliability"},
      {:regulatory_compliance, "Regulatory Compliance"},
      {:profit_margin, "Profit Margin"},
      {:demand_confidence, "Demand Confidence"},
      {:storage_feasibility, "Storage Feasibility"},
      {:brand_fit, "Brand Fit"},
      {:risk_level, "Risk Level"},
      {:time_to_market, "Time to Market"},
      {:sustainability, "Sustainability"}
    ]
  end

  defp score_color(s) when s >= 70, do: "text-emerald-600"
  defp score_color(s) when s >= 50, do: "text-amber-600"
  defp score_color(_), do: "text-red-600"

  defp score_bar_color(s) when s >= 70, do: "bg-emerald-500"
  defp score_bar_color(s) when s >= 50, do: "bg-amber-500"
  defp score_bar_color(_), do: "bg-red-500"

  defp recommendation_badge(:recommend), do: "badge-success"
  defp recommendation_badge(:conditional_recommend), do: "badge-warning"
  defp recommendation_badge(_), do: "badge-error"
end
