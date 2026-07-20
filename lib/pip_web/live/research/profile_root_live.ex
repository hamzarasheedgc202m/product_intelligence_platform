defmodule PipWeb.Live.Research.ProfileRootLive do
  @moduledoc """
  Product profile root — shows all 14 sections with completion status.
  Entry point for product researchers.
  """
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.ProductResearch
  alias Pip.Catalog
  alias Pip.Analysis
  alias Pip.Repo

  @sections [
    {:basic_info, "Basic Information", "hero-information-circle", "/basic"},
    {:quality, "Quality Standards", "hero-star", "/quality"},
    {:pricing, "Pricing & Costing", "hero-currency-dollar", "/pricing"},
    {:procurement, "Procurement Details", "hero-shopping-cart", "/procurement"},
    {:storage, "Storage Requirements", "hero-archive-box", "/storage"},
    {:packaging, "Packaging Details", "hero-gift", "/packaging"},
    {:demand, "Market Demand", "hero-arrow-trending-up", "/demand"},
    {:target_audience, "Target Audience", "hero-users", "/audience"},
    {:compliance, "Compliance", "hero-shield-check", "/compliance"},
    {:inventory_planning, "Inventory Planning", "hero-clipboard-document", "/inventory"},
    {:brand_marketing, "Brand & Marketing", "hero-megaphone", "/branding"},
    {:risk_analysis, "Risk Analysis", "hero-exclamation-triangle", "/risk"},
    {:financials, "Financial Projections", "hero-banknotes", "/financials"},
    {:future_growth, "Future Growth", "hero-rocket-launch", "/growth"}
  ]

  @impl true
  def mount(%{"id" => product_id}, _session, socket) do
    product = Catalog.get_product!(product_id)

    profile =
      case Repo.get_by(Pip.ProductResearch.ProductProfile, product_id: product_id) do
        nil ->
          {:ok, p} =
            ProductResearch.get_or_create_profile(product_id, socket.assigns.current_user.id)

          p

        p ->
          p
      end

    profile_with_sections =
      Repo.preload(profile, [
        :basic_info,
        :quality,
        :pricing,
        :procurement,
        :storage,
        :packaging,
        :demand,
        :target_audience,
        :compliance,
        :inventory_planning,
        :brand_marketing,
        :risk_analysis,
        :financials,
        :future_growth
      ])

    latest_analysis = Analysis.latest_run_for(product.name)

    {:ok,
     socket
     |> assign(:page_title, "#{product.name} — Profile")
     |> assign(:product, product)
     |> assign(:profile, profile_with_sections)
     |> assign(:sections, @sections)
     |> assign(:latest_analysis, latest_analysis)}
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-6">
        <%!-- Header --%>
        <div class="flex items-start gap-4">
          <.link navigate={"/products/#{@product.id}"} class="btn btn-ghost btn-sm btn-circle mt-1">
            <.icon name="hero-arrow-left" class="w-4 h-4" />
          </.link>
          <div class="flex-1">
            <h1 class="text-2xl font-bold">{@product.name}</h1>
            <p class="text-base-content/60 text-sm">Product Profile — 14 sections</p>
          </div>
        </div>

        <%!-- AI Analysis banner --%>
        <div class="card bg-gradient-to-r from-violet-600 to-indigo-600 text-white shadow-lg">
          <div class="card-body p-5 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div>
              <p class="text-violet-200 text-xs font-semibold uppercase tracking-wider">
                Recommended
              </p>
              <h2 class="font-bold text-lg">Use AI Analysis instead of manual entry</h2>
              <p class="text-violet-200 text-sm mt-1">
                Enter the product name and let 15 AI workers auto-discover all market intelligence for Pakistan.
              </p>
            </div>
            <div class="flex gap-2 shrink-0">
              <%= if @latest_analysis && @latest_analysis.report do %>
                <.link
                  navigate={~p"/analyze/#{@latest_analysis.id}"}
                  class="btn bg-white text-violet-700 hover:bg-violet-50 border-0 btn-sm gap-2"
                >
                  <.icon name="hero-document-text" class="w-4 h-4" /> View AI Report
                </.link>
              <% end %>
              <.link
                navigate={~p"/analyze"}
                class="btn btn-outline border-white/40 text-white hover:bg-white/10 btn-sm gap-2"
              >
                <.icon name="hero-sparkles" class="w-4 h-4" /> Analyze Product
              </.link>
            </div>
          </div>
        </div>

        <%!-- Overall completion --%>
        <div class="card bg-gradient-to-r from-indigo-500 to-purple-600 text-white shadow-lg">
          <div class="card-body p-5">
            <div class="flex items-center justify-between">
              <div>
                <p class="text-indigo-100 text-sm font-medium">Profile Completion</p>
                <p class="text-5xl font-black mt-1">{@profile.completion_percentage || 0}%</p>
              </div>
              <div class="w-20 h-20">
                <svg viewBox="0 0 36 36" class="w-20 h-20 -rotate-90">
                  <circle
                    cx="18"
                    cy="18"
                    r="15.9"
                    fill="none"
                    stroke="rgba(255,255,255,0.2)"
                    stroke-width="3"
                  />
                  <circle
                    cx="18"
                    cy="18"
                    r="15.9"
                    fill="none"
                    stroke="white"
                    stroke-width="3"
                    stroke-dasharray={"#{@profile.completion_percentage || 0} #{100 - (@profile.completion_percentage || 0)}"}
                    stroke-linecap="round"
                  />
                </svg>
              </div>
            </div>
            <div class="w-full bg-white/20 rounded-full h-1.5 mt-2">
              <div
                class="h-1.5 bg-white rounded-full transition-all"
                style={"width: #{@profile.completion_percentage || 0}%"}
              />
            </div>
          </div>
        </div>

        <%!-- Section cards grid --%>
        <div class="grid sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 gap-4">
          <%= for {key, label, icon, path} <- @sections do %>
            <% section_data = Map.get(@profile, key) %>
            <% complete? = section_data != nil %>
            <.link
              navigate={"/products/#{@product.id}/profile#{path}"}
              class={"card shadow-sm border-2 transition-all hover:shadow-md cursor-pointer #{if complete?, do: "bg-base-200 border-emerald-500/40", else: "bg-base-200 border-base-300 hover:border-indigo-400"}"}
            >
              <div class="card-body p-4">
                <div class="flex items-start justify-between">
                  <div class={"w-10 h-10 rounded-xl flex items-center justify-center shrink-0 #{if complete?, do: "bg-emerald-100 dark:bg-emerald-900/30", else: "bg-base-300"}"}>
                    <.icon
                      name={icon}
                      class={"w-5 h-5 #{if complete?, do: "text-emerald-600", else: "text-base-content/50"}"}
                    />
                  </div>
                  <%= if complete? do %>
                    <.icon name="hero-check-circle" class="w-5 h-5 text-emerald-500" />
                  <% else %>
                    <.icon name="hero-arrow-right-circle" class="w-5 h-5 text-base-content/30" />
                  <% end %>
                </div>
                <h3 class="font-semibold text-sm mt-3">{label}</h3>
                <p class="text-xs text-base-content/50">
                  {if complete?, do: "Completed ✓", else: "Click to fill"}
                </p>
              </div>
            </.link>
          <% end %>
        </div>

        <%!-- Actions --%>
        <div class="flex gap-3">
          <%= if @profile.completion_percentage >= 100 do %>
            <.link navigate={"/products/#{@product.id}/score"} class="btn btn-primary gap-2">
              <.icon name="hero-chart-bar" class="w-4 h-4" /> Calculate Score
            </.link>
          <% end %>
          <.link navigate={"/products/#{@product.id}"} class="btn btn-ghost gap-2">
            ← Back to Product
          </.link>
        </div>
      </div>
    </Layouts.app>
    """
  end
end
