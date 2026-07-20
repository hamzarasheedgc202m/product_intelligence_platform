defmodule PipWeb.Live.Analyze.ReportLive do
  @moduledoc """
  Full Product Intelligence Report dashboard.

  Displays all AI-discovered data, scores, pricing, SWOT analysis,
  and strategic recommendations after the 15-worker pipeline completes.
  """
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Analysis
  alias Pip.Analysis.ReportHelpers, as: RH

  @impl true
  def mount(%{"run_id" => run_id}, _session, socket) do
    run = Analysis.get_run_with_report!(run_id)
    report = run.report

    socket =
      socket
      |> assign(:page_title, "#{run.product_name} — Intelligence Report")
      |> assign(:run, run)
      |> assign(:report, report)
      |> assign(:snapshot, Analysis.get_market_intelligence_snapshot_for_run(run.id))
      |> assign(:worker_results, run.worker_results)
      |> assign(:supplier_results, Analysis.list_supplier_results(run.id))
      |> assign(:competitor_results, Analysis.list_competitor_results(run.id))
      |> assign(:ecommerce_data, worker_data(run.worker_results, "ecommerce_search"))
      |> assign(:demand_data, worker_data(run.worker_results, "market_demand"))
      |> assign(:active_tab, "summary")
      |> assign(:expanded_worker, nil)

    terminal_statuses =
      ~w(completed completed_with_warnings completed_with_partial_data failed timed_out cancelled)

    if run.status not in terminal_statuses do
      Phoenix.PubSub.subscribe(Pip.PubSub, Analysis.topic(run.id))
      {:ok, socket}
    else
      {:ok, socket}
    end
  end

  @impl true
  def handle_event("set_tab", %{"tab" => tab}, socket) do
    {:noreply, assign(socket, :active_tab, tab)}
  end

  def handle_event("toggle_worker", %{"key" => key}, socket) do
    new_key = if socket.assigns.expanded_worker == key, do: nil, else: key
    {:noreply, assign(socket, :expanded_worker, new_key)}
  end

  def handle_event("re_analyze", _params, socket) do
    case Analysis.re_analyze(socket.assigns.run.product_name, socket.assigns.current_user.id) do
      {:ok, run} ->
        {:noreply,
         socket
         |> put_flash(:info, "Re-analysis started for #{run.product_name}")
         |> push_navigate(to: ~p"/analyze")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, "Could not start re-analysis: #{reason}")}
    end
  end

  def handle_event("create_product", _params, socket) do
    case Analysis.create_product_from_run(socket.assigns.run.id, socket.assigns.current_user) do
      {:ok, product} ->
        {:noreply,
         socket
         |> put_flash(:info, "Product \"#{product.name}\" added to catalog.")
         |> push_navigate(to: ~p"/products/#{product.id}")}

      {:error, reason} ->
        {:noreply, put_flash(socket, :error, "Could not create product: #{inspect(reason)}")}
    end
  end

  @impl true
  def handle_info({:report_ready, _}, socket) do
    run = Analysis.get_run_with_report!(socket.assigns.run.id)

    {:noreply,
     socket
     |> assign(:run, run)
     |> assign(:report, run.report)
     |> assign(:snapshot, Analysis.get_market_intelligence_snapshot_for_run(run.id))
     |> assign(:worker_results, run.worker_results)
     |> assign(:supplier_results, Analysis.list_supplier_results(run.id))
     |> assign(:competitor_results, Analysis.list_competitor_results(run.id))
     |> assign(:ecommerce_data, worker_data(run.worker_results, "ecommerce_search"))
     |> assign(:demand_data, worker_data(run.worker_results, "market_demand"))}
  end

  def handle_info({:analysis_complete, _}, socket) do
    run = Analysis.get_run_with_report!(socket.assigns.run.id)

    {:noreply,
     socket
     |> assign(:run, run)
     |> assign(:report, run.report)
     |> assign(:snapshot, Analysis.get_market_intelligence_snapshot_for_run(run.id))
     |> assign(:worker_results, run.worker_results)
     |> assign(:supplier_results, Analysis.list_supplier_results(run.id))
     |> assign(:competitor_results, Analysis.list_competitor_results(run.id))
     |> assign(:ecommerce_data, worker_data(run.worker_results, "ecommerce_search"))
     |> assign(:demand_data, worker_data(run.worker_results, "market_demand"))}
  end

  def handle_info({:worker_completed, _}, socket), do: {:noreply, socket}
  def handle_info({:worker_failed, _}, socket), do: {:noreply, socket}
  def handle_info({:worker_timed_out, _}, socket), do: {:noreply, socket}
  def handle_info({:analysis_state_changed, _}, socket), do: {:noreply, socket}

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="space-y-6 max-w-6xl mx-auto">
        <%!-- Header --%>
        <div class="flex flex-wrap items-start justify-between gap-4">
          <div class="flex items-start gap-3">
            <.link navigate="/analyze" class="btn btn-ghost btn-sm btn-circle mt-1">
              <.icon name="hero-arrow-left" class="w-4 h-4" />
            </.link>
            <div>
              <div class="flex items-center gap-2 flex-wrap">
                <h1 class="text-2xl font-bold">{@run.product_name}</h1>
                <span class="badge badge-sm badge-ghost">v{@run.version}</span>
                <span class="badge badge-sm badge-ghost">🇵🇰 Pakistan</span>
              </div>
              <%= if @report do %>
                <p class="text-sm text-base-content/50 mt-0.5">
                  {@report.category} · {@report.subcategory}
                </p>
              <% end %>
            </div>
          </div>
          <div class="flex gap-2 flex-wrap">
            <button phx-click="re_analyze" class="btn btn-ghost btn-sm gap-2">
              <.icon name="hero-arrow-path" class="w-4 h-4" /> Re-analyze
            </button>
            <.link navigate="/analyze/history" class="btn btn-ghost btn-sm gap-2">
              <.icon name="hero-clock" class="w-4 h-4" /> History
            </.link>
            <.link navigate="/analyze/dashboard" class="btn btn-ghost btn-sm gap-2">
              <.icon name="hero-chart-bar" class="w-4 h-4" /> Dashboard
            </.link>
            <%= if @report && is_nil(@run.product_id) do %>
              <button phx-click="create_product" class="btn btn-primary btn-sm gap-2">
                <.icon name="hero-plus" class="w-4 h-4" /> Add to Catalog
              </button>
            <% end %>
          </div>
        </div>

        <%= if @run.status not in ["completed", "completed_with_warnings", "completed_with_partial_data", "completed_partial", "failed", "timed_out", "cancelled"] do %>
          <%!-- Still running --%>
          <div class="card bg-gradient-to-r from-violet-600 to-indigo-600 text-white shadow-xl">
            <div class="card-body p-8 text-center">
              <span class="loading loading-spinner loading-lg mx-auto mb-4"></span>
              <h2 class="text-xl font-bold">Analysis in progress…</h2>
              <p class="text-violet-200 text-sm mt-1">
                {@run.completed_workers}/{@run.total_workers} modules complete
              </p>
              <div class="w-full max-w-md mx-auto bg-white/20 rounded-full h-2 mt-4">
                <div
                  class="h-2 bg-white rounded-full transition-all duration-700"
                  style={"width: #{min(100, round(@run.completed_workers / @run.total_workers * 100))}%"}
                />
              </div>
            </div>
          </div>
        <% else %>
          <%= if @report do %>
            <%!-- Hero score card --%>
            <div class="card bg-gradient-to-br from-violet-600 via-indigo-600 to-blue-700 text-white shadow-2xl overflow-hidden">
              <div class="card-body p-6 sm:p-8">
                <div class="flex flex-col lg:flex-row lg:items-center justify-between gap-6">
                  <div class="flex-1">
                    <p class="text-violet-200 text-xs font-semibold uppercase tracking-widest mb-2">
                      Overall Product Intelligence Score
                    </p>
                    <div class="flex items-end gap-3">
                      <span class="text-6xl sm:text-7xl font-black leading-none">
                        {@report.overall_score || 0}%
                      </span>
                      <div class="pb-2">
                        <span class={recommendation_badge_class(@report.recommendation)}>
                          {RH.recommendation_icon(@report.recommendation)}
                          {RH.format_recommendation(@report.recommendation)}
                        </span>
                        <p class="text-violet-200 text-xs mt-1">
                          Confidence: {@report.confidence_score || 0}%
                        </p>
                      </div>
                    </div>
                  </div>
                  <div class="grid grid-cols-2 sm:grid-cols-4 gap-3 lg:max-w-lg">
                    <.hero_stat
                      label="Demand"
                      value={"#{@report.demand_score || 0}%"}
                      sub={RH.demand_level(@report.demand_score)}
                    />
                    <.hero_stat
                      label="Competition"
                      value={"#{@report.competition_score || 0}%"}
                      sub={RH.competition_level(@report.competition_score)}
                    />
                    <.hero_stat
                      label="Availability"
                      value={"#{@report.availability_score || 0}%"}
                      sub={RH.score_level(@report.availability_score)}
                    />
                    <.hero_stat
                      label="Margin"
                      value={RH.format_percent(@report.estimated_gross_margin)}
                      sub="Gross est."
                    />
                  </div>
                </div>
              </div>
            </div>

            <%!-- Score dashboard grid --%>
            <div class="grid sm:grid-cols-2 lg:grid-cols-4 gap-4">
              <%= for {key, score} <- RH.dashboard_scores(@report) do %>
                <.score_card label={RH.score_label(key)} score={score} />
              <% end %>
              <.score_card label="Overall Score" score={@report.overall_score} highlight={true} />
            </div>

            <%= if @snapshot do %>
              <div class="card bg-gradient-to-br from-slate-900 to-slate-700 text-white shadow-xl">
                <div class="card-body p-5">
                  <div class="flex items-center justify-between gap-2">
                    <div>
                      <p class="text-xs uppercase tracking-[0.3em] text-slate-300">
                        Historical Snapshot
                      </p>
                      <h2 class="font-semibold text-lg">Version {@run.version} intelligence view</h2>
                    </div>
                    <span class={recommendation_badge_class(@snapshot.recommendation)}>
                      {RH.format_recommendation(@snapshot.recommendation)}
                    </span>
                  </div>
                  <div class="grid sm:grid-cols-2 lg:grid-cols-4 gap-3 mt-4">
                    <.hero_stat
                      label="Overall"
                      value={"#{@snapshot.score_overall || 0}%"}
                      sub="Overall score"
                    />
                    <.hero_stat
                      label="Demand"
                      value={"#{@snapshot.score_demand || 0}%"}
                      sub="Demand traction"
                    />
                    <.hero_stat
                      label="Competition"
                      value={"#{@snapshot.score_competition || 0}%"}
                      sub="Competitive pressure"
                    />
                    <.hero_stat
                      label="Confidence"
                      value={"#{@snapshot.confidence_score || 0}%"}
                      sub="Analyst confidence"
                    />
                  </div>
                </div>
              </div>
            <% end %>

            <%!-- Pricing & market snapshot --%>
            <div class="grid lg:grid-cols-2 gap-4">
              <div class="card bg-base-200 border border-base-300 shadow-sm">
                <div class="card-body p-5">
                  <h2 class="font-bold text-sm uppercase tracking-wider text-base-content/50 mb-4">
                    Pricing Intelligence
                  </h2>
                  <dl class="space-y-3">
                    <.detail_row
                      label="Retail Price Range"
                      value={RH.format_price_range(@report.retail_price_low, @report.retail_price_high) <> " per kg"}
                    />
                    <.detail_row
                      label="Average Retail"
                      value={RH.format_pkr(@report.retail_price_avg)}
                    />
                    <.detail_row
                      label="Wholesale Range"
                      value={RH.format_price_range(@report.wholesale_price_low, @report.wholesale_price_high) <> " per kg"}
                    />
                    <.detail_row
                      label="Est. Gross Margin"
                      value={RH.format_percent(@report.estimated_gross_margin)}
                    />
                    <.detail_row
                      label="Est. Net Margin"
                      value={RH.format_percent(@report.estimated_net_margin)}
                    />
                    <.detail_row label="Est. ROI" value={RH.format_percent(@report.estimated_roi)} />
                  </dl>
                </div>
              </div>

              <div class="card bg-base-200 border border-base-300 shadow-sm">
                <div class="card-body p-5">
                  <h2 class="font-bold text-sm uppercase tracking-wider text-base-content/50 mb-4">
                    Market Snapshot
                  </h2>
                  <dl class="space-y-3">
                    <.detail_row
                      label="Trend"
                      value={"#{RH.trend_label(@report.trend_direction)} over #{@report.trend_period || "recent period"}"}
                    />
                    <.detail_row
                      label="Seasonality"
                      value={String.capitalize(@report.seasonality || "—")}
                    />
                    <.detail_row label="Target Audience" value={@report.target_audience} />
                    <.detail_row
                      label="Risk Level"
                      value={
                        String.capitalize(@report.risk_level || RH.risk_display(@report.risk_score))
                      }
                    />
                    <.detail_row
                      label="Storage"
                      value={"#{@report.storage_type || "—"}, #{@report.storage_temp || "—"}, shelf life #{@report.shelf_life || "—"}"}
                    />
                    <.detail_row label="Product Type" value={@report.product_type} />
                    <.detail_row label="Industry" value={@report.industry} />
                  </dl>
                </div>
              </div>
            </div>

            <%= if @supplier_results != [] || @competitor_results != [] do %>
              <div class="grid lg:grid-cols-2 gap-4">
                <%= if @supplier_results != [] do %>
                  <div class="card bg-base-200 border border-base-300 shadow-sm">
                    <div class="card-body p-5">
                      <h2 class="font-bold text-sm uppercase tracking-wider text-base-content/50 mb-4">
                        Supplier Signals
                      </h2>
                      <div class="space-y-3">
                        <%= for supplier <- @supplier_results do %>
                          <div class="rounded-xl border border-base-300 bg-base-100/80 p-3">
                            <div class="flex items-center justify-between gap-2">
                              <p class="font-semibold">{supplier.company_name}</p>
                              <span class="badge badge-sm badge-outline">
                                {supplier.company_type || "Supplier"}
                              </span>
                            </div>
                            <p class="text-sm text-base-content/60 mt-1">
                              {supplier.location || "Location pending"}
                            </p>
                          </div>
                        <% end %>
                      </div>
                    </div>
                  </div>
                <% end %>
                <%= if @competitor_results != [] do %>
                  <div class="card bg-base-200 border border-base-300 shadow-sm">
                    <div class="card-body p-5">
                      <h2 class="font-bold text-sm uppercase tracking-wider text-base-content/50 mb-4">
                        Competitor Signals
                      </h2>
                      <div class="space-y-3">
                        <%= for competitor <- @competitor_results do %>
                          <div class="rounded-xl border border-base-300 bg-base-100/80 p-3">
                            <div class="flex items-center justify-between gap-2">
                              <p class="font-semibold">{competitor.competitor_name}</p>
                              <span class="badge badge-sm badge-outline">
                                {competitor.positioning || "Market"}
                              </span>
                            </div>
                            <p class="text-sm text-base-content/60 mt-1">
                              {competitor.market_share || "Share pending"}
                            </p>
                          </div>
                        <% end %>
                      </div>
                    </div>
                  </div>
                <% end %>
              </div>
            <% end %>

            <%!-- Live market listings from e-commerce search --%>
            <%= if @ecommerce_data do %>
              <div class="card bg-base-200 border border-base-300 shadow-sm">
                <div class="card-body p-5">
                  <div class="flex items-center justify-between mb-4">
                    <h2 class="font-bold text-sm uppercase tracking-wider text-base-content/50">
                      Live Market Listings — Pakistan
                    </h2>
                    <span class={data_quality_badge(@ecommerce_data["data_quality"])}>
                      {String.capitalize(@ecommerce_data["data_quality"] || "estimated")} data
                    </span>
                  </div>
                  <%= if @ecommerce_data["all_sellers_price_range"] do %>
                    <p class="text-sm text-base-content/70 mb-4">
                      {@ecommerce_data["all_sellers_price_range"]}
                    </p>
                  <% end %>
                  <div class="overflow-x-auto">
                    <table class="table table-sm">
                      <thead>
                        <tr class="text-xs uppercase text-base-content/50">
                          <th>Platform</th>
                          <th>Product</th>
                          <th>Price (PKR)</th>
                          <th>Link</th>
                        </tr>
                      </thead>
                      <tbody>
                        <%= for listing <- market_listings(@ecommerce_data) do %>
                          <tr>
                            <td>
                              <span class="badge badge-sm badge-ghost">{listing["platform"]}</span>
                            </td>
                            <td class="max-w-xs truncate text-sm">{listing["title"]}</td>
                            <td class="font-semibold">{listing["price"]}</td>
                            <td>
                              <%= if listing["url"] do %>
                                <a
                                  href={listing["url"]}
                                  target="_blank"
                                  rel="noopener"
                                  class="link link-primary text-xs"
                                >
                                  View
                                </a>
                              <% end %>
                            </td>
                          </tr>
                        <% end %>
                      </tbody>
                    </table>
                  </div>
                </div>
              </div>
            <% end %>

            <%!-- Demand intelligence --%>
            <%= if @demand_data do %>
              <div class="card bg-base-200 border border-base-300 shadow-sm">
                <div class="card-body p-5">
                  <h2 class="font-bold text-sm uppercase tracking-wider text-base-content/50 mb-4">
                    Demand & Purchase Behavior
                  </h2>
                  <dl class="grid sm:grid-cols-2 gap-3">
                    <.detail_row label="Need Type" value={format_need(@demand_data["need_type"])} />
                    <.detail_row
                      label="Demand Level"
                      value={String.capitalize(@demand_data["demand_level"] || "—")}
                    />
                    <.detail_row
                      label="Search Frequency"
                      value={String.capitalize(@demand_data["search_frequency"] || "—")}
                    />
                    <.detail_row
                      label="Purchase Frequency"
                      value={String.capitalize(@demand_data["purchase_frequency"] || "—")}
                    />
                    <.detail_row
                      label="Monthly Search Est."
                      value={@demand_data["monthly_search_estimate"] || "—"}
                    />
                    <.detail_row
                      label="Market Applicability"
                      value={String.capitalize(@demand_data["market_applicability"] || "—")}
                    />
                  </dl>
                  <%= if @demand_data["need_category_explanation"] do %>
                    <p class="text-sm text-base-content/70 mt-3">
                      {@demand_data["need_category_explanation"]}
                    </p>
                  <% end %>
                  <%= if @demand_data["market_applicability_reason"] do %>
                    <p class="text-sm text-base-content/70 mt-2">
                      {@demand_data["market_applicability_reason"]}
                    </p>
                  <% end %>
                </div>
              </div>
            <% end %>

            <%!-- Keywords --%>
            <%= if @report.keywords && length(@report.keywords) > 0 do %>
              <div class="flex flex-wrap gap-2">
                <%= for kw <- @report.keywords do %>
                  <span class="badge badge-outline badge-sm">{kw}</span>
                <% end %>
              </div>
            <% end %>

            <%!-- Tabbed narrative sections --%>
            <div class="card bg-base-200 border border-base-300 shadow-sm">
              <div class="border-b border-base-300 px-4 pt-4">
                <div class="flex gap-1 overflow-x-auto">
                  <%= for {tab, label} <- narrative_tabs() do %>
                    <button
                      phx-click="set_tab"
                      phx-value-tab={tab}
                      class={tab_class(@active_tab == tab)}
                    >
                      {label}
                    </button>
                  <% end %>
                </div>
              </div>
              <div class="card-body p-5 sm:p-6">
                <%= case @active_tab do %>
                  <% "summary" -> %>
                    <div class="prose prose-sm max-w-none dark:prose-invert">
                      <p class="whitespace-pre-line leading-relaxed text-base-content/80">
                        {@report.executive_summary}
                      </p>
                    </div>
                  <% "swot" -> %>
                    <%= if @report.swot_analysis do %>
                      <div class="grid sm:grid-cols-2 gap-4">
                        <.swot_section
                          title="Strengths"
                          items={@report.swot_analysis["strengths"]}
                          color="emerald"
                        />
                        <.swot_section
                          title="Weaknesses"
                          items={@report.swot_analysis["weaknesses"]}
                          color="amber"
                        />
                        <.swot_section
                          title="Opportunities"
                          items={@report.swot_analysis["opportunities"]}
                          color="blue"
                        />
                        <.swot_section
                          title="Threats"
                          items={@report.swot_analysis["threats"]}
                          color="red"
                        />
                      </div>
                    <% end %>
                  <% "opportunity" -> %>
                    <p class="whitespace-pre-line leading-relaxed text-base-content/80">
                      {@report.business_opportunity}
                    </p>
                  <% "marketing" -> %>
                    <p class="whitespace-pre-line leading-relaxed text-base-content/80">
                      {@report.marketing_strategy}
                    </p>
                  <% "launch" -> %>
                    <p class="whitespace-pre-line leading-relaxed text-base-content/80">
                      {@report.launch_strategy}
                    </p>
                  <% "pricing" -> %>
                    <p class="whitespace-pre-line leading-relaxed text-base-content/80">
                      {@report.pricing_recommendation}
                    </p>
                  <% "risk" -> %>
                    <p class="whitespace-pre-line leading-relaxed text-base-content/80">
                      {@report.risk_summary}
                    </p>
                  <% _ -> %>
                    <p class="text-base-content/50">No content available.</p>
                <% end %>
              </div>
            </div>

            <%!-- Worker research data --%>
            <div class="card bg-base-200 border border-base-300 shadow-sm">
              <div class="card-body p-5">
                <h2 class="font-bold text-sm uppercase tracking-wider text-base-content/50 mb-4">
                  Research Modules (20 Workers)
                </h2>
                <div class="space-y-2">
                  <%= for wr <- Enum.sort_by(@worker_results, & &1.worker_key) do %>
                    <div class="rounded-xl border border-base-300 overflow-hidden">
                      <button
                        phx-click="toggle_worker"
                        phx-value-key={wr.worker_key}
                        class="w-full flex items-center justify-between gap-3 px-4 py-3 hover:bg-base-300/50 transition-colors text-left"
                      >
                        <div class="flex items-center gap-3">
                          <span class={worker_status_dot(wr.status)}></span>
                          <span class="font-medium text-sm">{RH.worker_label(wr.worker_key)}</span>
                        </div>
                        <div class="flex items-center gap-2">
                          <%= if wr.duration_ms do %>
                            <span class="text-xs text-base-content/40">{wr.duration_ms}ms</span>
                          <% end %>
                          <span class={worker_status_badge(wr.status)}>
                            {String.capitalize(wr.status)}
                          </span>
                          <.icon
                            name={
                              if @expanded_worker == wr.worker_key,
                                do: "hero-chevron-up",
                                else: "hero-chevron-down"
                            }
                            class="w-4 h-4 text-base-content/40"
                          />
                        </div>
                      </button>
                      <%= if @expanded_worker == wr.worker_key do %>
                        <div class="px-4 py-3 border-t border-base-300 bg-base-100 space-y-3">
                          <%= if wr.status == "failed" do %>
                            <div class="alert alert-error py-2 text-sm">
                              <span>
                                ⚠️ {wr.failure_reason ||
                                  "Module incomplete: search timeout or provider limit exceeded"}
                              </span>
                            </div>
                            <p class="text-[10px] text-base-content/40">
                              Error Detail: {wr.error_message}
                            </p>
                          <% else %>
                            <div class="flex items-center justify-between text-xs text-base-content/60 border-b pb-2">
                              <span>
                                Confidence Score:
                                <strong class="text-violet-600">{wr.confidence_score || 70}%</strong>
                              </span>
                              <span>
                                Data Quality:
                                <span class="badge badge-sm badge-ghost">
                                  {String.capitalize(wr.result_data["data_quality"] || "estimated")}
                                </span>
                              </span>
                            </div>

                            <%= if wr.result_data["key_findings"] || wr.result_data["key_observations"] || wr.result_data["description"] do %>
                              <div class="text-sm text-base-content/85 leading-relaxed bg-base-200/50 p-3 rounded-lg border border-base-300">
                                {wr.result_data["key_findings"] || wr.result_data["key_observations"] ||
                                  wr.result_data["description"]}
                              </div>
                            <% end %>

                            <%= if wr.result_data["sources"] && length(wr.result_data["sources"]) > 0 do %>
                              <div class="text-xs space-y-1">
                                <span class="font-semibold text-base-content/50">Sources Used:</span>
                                <ul class="list-disc pl-4 space-y-1 text-violet-600">
                                  <%= for src <- wr.result_data["sources"] do %>
                                    <li>
                                      <a
                                        href={src["url"] || "#"}
                                        target="_blank"
                                        class="hover:underline truncate max-w-md block"
                                      >
                                        {src["title"] || src["url"] || "Reference link"}
                                      </a>
                                    </li>
                                  <% end %>
                                </ul>
                              </div>
                            <% end %>

                            <div class="collapse collapse-arrow bg-base-200/30 border border-base-300 rounded-lg">
                              <input type="checkbox" />
                              <div class="collapse-title text-xs font-semibold text-base-content/60 py-2 min-h-0">
                                View Raw JSON Payload
                              </div>
                              <div class="collapse-content">
                                <pre
                                  phx-no-curly-interpolation
                                  class="text-[11px] font-mono overflow-x-auto p-3 rounded bg-base-300/40 text-base-content/70 max-h-60 overflow-y-auto"
                                >
                                  <%= Jason.encode!(wr.result_data, pretty: true) %>
                                </pre>
                              </div>
                            </div>
                          <% end %>
                        </div>
                      <% end %>
                    </div>
                  <% end %>
                </div>
              </div>
            </div>
          <% else %>
            <div class="alert alert-warning">
              <.icon name="hero-exclamation-triangle" class="w-5 h-5" />
              <span>Analysis completed but no report was generated. Try re-analyzing.</span>
            </div>
          <% end %>
        <% end %>
      </div>
    </Layouts.app>
    """
  end

  # ── Function components ────────────────────────────────────────────────────

  attr :label, :string, required: true
  attr :value, :string, required: true
  attr :sub, :string, default: nil

  defp hero_stat(assigns) do
    ~H"""
    <div class="bg-white/10 rounded-xl p-3 text-center backdrop-blur-sm">
      <p class="text-violet-200 text-xs">{@label}</p>
      <p class="text-xl font-bold mt-0.5">{@value}</p>
      <%= if @sub do %>
        <p class="text-violet-300 text-xs">{@sub}</p>
      <% end %>
    </div>
    """
  end

  attr :label, :string, required: true
  attr :score, :integer, default: nil
  attr :highlight, :boolean, default: false

  defp score_card(assigns) do
    ~H"""
    <div class={[
      "card border shadow-sm",
      @highlight &&
        "bg-gradient-to-br from-violet-50 to-indigo-50 dark:from-violet-900/20 dark:to-indigo-900/20 border-violet-300 dark:border-violet-700",
      !@highlight && "bg-base-200 border-base-300"
    ]}>
      <div class="card-body p-4">
        <p class="text-xs font-semibold text-base-content/50 uppercase tracking-wider truncate">
          {@label}
        </p>
        <div class="flex items-end justify-between mt-1">
          <span class={["text-2xl font-black", score_text_class(@score)]}>
            {@score || 0}%
          </span>
          <span class="text-xs text-base-content/40">{RH.score_level(@score)}</span>
        </div>
        <div class="w-full bg-base-300 rounded-full h-1.5 mt-2">
          <div
            class={["h-1.5 rounded-full transition-all", score_bar_class(@score)]}
            style={"width: #{@score || 0}%"}
          />
        </div>
      </div>
    </div>
    """
  end

  attr :label, :string, required: true
  attr :value, :string, default: nil

  defp detail_row(assigns) do
    ~H"""
    <div class="flex flex-col sm:flex-row sm:items-start gap-1 sm:gap-4">
      <dt class="text-xs font-semibold text-base-content/50 uppercase tracking-wider sm:w-40 shrink-0">
        {@label}
      </dt>
      <dd class="text-sm text-base-content/80 flex-1">{@value || "—"}</dd>
    </div>
    """
  end

  attr :title, :string, required: true
  attr :items, :list, default: []
  attr :color, :string, required: true

  defp swot_section(assigns) do
    ~H"""
    <div class={"rounded-xl border p-4 #{swot_border_class(@color)}"}>
      <h3 class={"font-bold text-sm mb-3 #{swot_title_class(@color)}"}>{@title}</h3>
      <ul class="space-y-2">
        <%= for item <- @items || [] do %>
          <li class="text-sm text-base-content/70 flex gap-2">
            <span class="text-base-content/30 shrink-0">•</span>
            <span>{item}</span>
          </li>
        <% end %>
      </ul>
    </div>
    """
  end

  # ── Helpers ──────────────────────────────────────────────────────────────

  defp narrative_tabs do
    [
      {"summary", "Executive Summary"},
      {"swot", "SWOT Analysis"},
      {"opportunity", "Business Opportunity"},
      {"marketing", "Marketing Strategy"},
      {"launch", "Launch Strategy"},
      {"pricing", "Pricing Strategy"},
      {"risk", "Risk Assessment"}
    ]
  end

  defp tab_class(true),
    do:
      "px-4 py-2 text-sm font-medium rounded-t-lg bg-base-100 text-violet-600 border border-b-0 border-base-300 whitespace-nowrap"

  defp tab_class(false),
    do:
      "px-4 py-2 text-sm font-medium rounded-t-lg text-base-content/50 hover:text-base-content hover:bg-base-300/50 whitespace-nowrap"

  defp recommendation_badge_class("launch_immediately"),
    do: "badge badge-lg bg-emerald-500/20 text-emerald-100 border-emerald-400/30 font-semibold"

  defp recommendation_badge_class("launch_later"),
    do: "badge badge-lg bg-blue-500/20 text-blue-100 border-blue-400/30 font-semibold"

  defp recommendation_badge_class("research_more"),
    do: "badge badge-lg bg-amber-500/20 text-amber-100 border-amber-400/30 font-semibold"

  defp recommendation_badge_class("reject"),
    do: "badge badge-lg bg-red-500/20 text-red-100 border-red-400/30 font-semibold"

  defp recommendation_badge_class(_), do: "badge badge-lg bg-white/10 text-white border-white/20"

  defp score_text_class(s) when is_integer(s) and s >= 80,
    do: "text-emerald-600 dark:text-emerald-400"

  defp score_text_class(s) when is_integer(s) and s >= 60,
    do: "text-amber-600 dark:text-amber-400"

  defp score_text_class(_), do: "text-red-600 dark:text-red-400"

  defp score_bar_class(s) when is_integer(s) and s >= 80, do: "bg-emerald-500"
  defp score_bar_class(s) when is_integer(s) and s >= 60, do: "bg-amber-500"
  defp score_bar_class(_), do: "bg-red-500"

  defp worker_status_dot("completed"), do: "w-2 h-2 rounded-full bg-emerald-500 shrink-0"

  defp worker_status_dot("running"),
    do: "w-2 h-2 rounded-full bg-amber-500 animate-pulse shrink-0"

  defp worker_status_dot("failed"), do: "w-2 h-2 rounded-full bg-red-500 shrink-0"
  defp worker_status_dot(_), do: "w-2 h-2 rounded-full bg-base-content/20 shrink-0"

  defp worker_status_badge("completed"), do: "badge badge-xs badge-success"
  defp worker_status_badge("running"), do: "badge badge-xs badge-warning"
  defp worker_status_badge("failed"), do: "badge badge-xs badge-error"
  defp worker_status_badge(_), do: "badge badge-xs badge-ghost"

  defp swot_border_class("emerald"),
    do: "border-emerald-300 dark:border-emerald-700 bg-emerald-50/50 dark:bg-emerald-900/10"

  defp swot_border_class("amber"),
    do: "border-amber-300 dark:border-amber-700 bg-amber-50/50 dark:bg-amber-900/10"

  defp swot_border_class("blue"),
    do: "border-blue-300 dark:border-blue-700 bg-blue-50/50 dark:bg-blue-900/10"

  defp swot_border_class("red"),
    do: "border-red-300 dark:border-red-700 bg-red-50/50 dark:bg-red-900/10"

  defp swot_border_class(_), do: "border-base-300"

  defp swot_title_class("emerald"), do: "text-emerald-700 dark:text-emerald-400"
  defp swot_title_class("amber"), do: "text-amber-700 dark:text-amber-400"
  defp swot_title_class("blue"), do: "text-blue-700 dark:text-blue-400"
  defp swot_title_class("red"), do: "text-red-700 dark:text-red-400"
  defp swot_title_class(_), do: "text-base-content"

  defp worker_data(worker_results, key) do
    worker_results
    |> Enum.find(&(&1.worker_key == key))
    |> case do
      nil -> nil
      wr -> wr.result_data
    end
  end

  defp market_listings(data) when is_map(data) do
    (data["market_listings"] || data["listings"] || [])
    |> Enum.take(12)
    |> Enum.map(fn l ->
      %{
        "platform" => l["platform"] || "—",
        "title" => l["title"] || "—",
        "price" => format_listing_price(l),
        "url" => l["url"]
      }
    end)
  end

  defp market_listings(_), do: []

  defp format_listing_price(%{"price_pkr" => p}) when not is_nil(p), do: RH.format_pkr(p)
  defp format_listing_price(%{"price_text" => t}), do: t || "—"
  defp format_listing_price(_), do: "—"

  defp format_need(nil), do: "—"
  defp format_need(need), do: need |> String.replace("_", " ") |> String.capitalize()

  defp data_quality_badge("live"), do: "badge badge-sm badge-success"
  defp data_quality_badge("partial"), do: "badge badge-sm badge-warning"
  defp data_quality_badge(_), do: "badge badge-sm badge-ghost"
end
