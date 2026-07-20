defmodule PipWeb.Live.Analyze.AnalyzeLive do
  @moduledoc """
  Primary AI Product Intelligence entry point.

  User types a product name → clicks Analyze Product → watches 20 parallel
  and sequential Oban workers run in real-time via PubSub → redirected to report.
  """
  use PipWeb, :live_view
  on_mount {PipWeb.UserAuth, :require_authenticated_user}

  alias Pip.Analysis
  alias Pip.Analysis.AnalysisOrchestrator

  # Complete 20-module metadata
  @worker_meta [
    {"identify_product", "🔍", "Identify Product", "Category, type, industry, keywords"},
    {"internet_search", "🌐", "Google Search Analysis", "Blogs, news, food & organic websites"},
    {"google_shopping", "🛍️", "Google Shopping Analysis",
     "Serper Shopping, prices and availability"},
    {"ecommerce_search", "🛒", "Pakistani Ecommerce Analysis",
     "Daraz, Metro, Naheed, Carrefour, Imtiaz…"},
    {"organic_stores", "🌿", "Organic Store Analysis",
     "Health shops, organic brands, retail prices"},
    {"competitor_analysis", "⚔️", "Competitor Analysis", "Pakistani brands, market leaders"},
    {"supplier_discovery", "🏭", "Supplier Discovery", "Manufacturers, importers, distributors"},
    {"manufacturer_discovery", "🏗️", "Manufacturer Discovery",
     "Industrial zones, SMEDA, local production"},
    {"wholesale_market", "🏪", "Wholesale Market Analysis",
     "Jodia Bazaar, mandi rates, wholesale prices"},
    {"pricing_analysis", "💰", "Pricing Intelligence", "Retail range, price stability, markups"},
    {"google_trends", "📈", "Google Trends", "Search trends, seasonality, interest"},
    {"market_demand", "📊", "Demand Intelligence", "Demand score, popularity, saturation"},
    {"customer_analysis", "👥", "Target Audience Analysis",
     "Target audience, demographics, lifestyle"},
    {"storage_analysis", "📦", "Storage Analysis", "Temperature, humidity, shelf life"},
    {"packaging_analysis", "🎁", "Packaging Analysis", "Common sizes, types, materials"},
    {"risk_analysis", "⚠️", "Risk Analysis", "Supply, storage, demand, expiry risks"},
    {"profitability_estimation", "💹", "Profitability Analysis",
     "Margins, ROI, wholesale pricing"},
    {"swot_generation", "📝", "SWOT Generation", "Strengths, weaknesses, opportunities, threats"},
    {"ai_recommendation", "🤖", "AI Recommendation", "Executive summary, SWOT, strategy"},
    {"final_intelligence", "🎉", "Final Product Intelligence Engine",
     "Consolidate and compile final report"}
  ]

  @impl true
  def mount(_params, _session, socket) do
    if connected?(socket), do: schedule_refresh()

    {:ok,
     socket
     |> assign(:page_title, "AI Product Analysis")
     |> assign(:product_name, "")
     |> assign(:analyzing, false)
     |> assign(:run, nil)
     |> assign(:worker_statuses, %{})
     |> assign(:worker_details, %{})
     |> assign(:worker_confidences, %{})
     |> assign(:error, nil)
     |> assign(:completed_count, 0)
     |> assign(:critical_retrying, false)
     |> assign(:critical_retry_round, 0)
     |> assign(:critical_retry_max, 2)
     |> assign(:critical_retry_modules, [])
     |> assign(:recent_runs, Analysis.list_runs(limit: 6))}
  end

  @impl true
  def handle_event("analyze", %{"product_name" => raw}, socket) do
    product_name = String.trim(raw)

    cond do
      product_name == "" ->
        {:noreply, assign(socket, :error, "Please enter a product name")}

      String.length(product_name) < 2 ->
        {:noreply, assign(socket, :error, "Product name must be at least 2 characters")}

      true ->
        case Analysis.start_analysis(product_name, socket.assigns.current_user.id) do
          {:ok, run} ->
            Phoenix.PubSub.subscribe(Pip.PubSub, Analysis.topic(run.id))

            initial_statuses =
              @worker_meta |> Map.new(fn {key, _, _, _} -> {key, "pending"} end)

            {:noreply,
             socket
             |> assign(:product_name, product_name)
             |> assign(:analyzing, true)
             |> assign(:run, run)
             |> assign(:worker_statuses, initial_statuses)
             |> assign(:worker_details, %{})
             |> assign(:worker_confidences, %{})
             |> assign(:error, nil)
             |> assign(:completed_count, 0)
             |> assign(:critical_retrying, false)
             |> assign(:critical_retry_round, 0)
             |> assign(:critical_retry_modules, [])}

          {:error, reason} ->
            {:noreply, assign(socket, :error, "Failed to start: #{inspect(reason)}")}
        end
    end
  end

  def handle_event("reset", _params, socket) do
    {:noreply,
     socket
     |> assign(:product_name, "")
     |> assign(:analyzing, false)
     |> assign(:run, nil)
     |> assign(:worker_statuses, %{})
     |> assign(:worker_details, %{})
     |> assign(:worker_confidences, %{})
     |> assign(:error, nil)
     |> assign(:completed_count, 0)
     |> assign(:critical_retrying, false)
     |> assign(:critical_retry_round, 0)
     |> assign(:critical_retry_modules, [])
     |> assign(:recent_runs, Analysis.list_runs(limit: 6))}
  end

  def handle_event("retry_critical", _params, socket) do
    run = socket.assigns.run

    if run do
      # Find failed critical modules from current worker statuses
      failed_critical =
        AnalysisOrchestrator.critical_modules()
        |> Map.keys()
        |> Enum.filter(fn key ->
          status = Map.get(socket.assigns.worker_statuses, key)
          status in ["failed", "timed_out"]
        end)

      if failed_critical == [] do
        # Also check for low confidence modules
        low_confidence =
          AnalysisOrchestrator.critical_modules()
          |> Enum.filter(fn {key, threshold} ->
            status = Map.get(socket.assigns.worker_statuses, key)
            confidence = Map.get(socket.assigns.worker_confidences, key)
            status == "completed" and is_integer(confidence) and confidence < threshold
          end)
          |> Enum.map(fn {key, _} -> key end)

        if low_confidence == [] do
          {:noreply, assign(socket, :error, "No failed critical modules to retry")}
        else
          case AnalysisOrchestrator.manual_retry_critical_modules(run.id, low_confidence) do
            {:ok, :retried} ->
              {:noreply,
               socket
               |> assign(:error, nil)
               |> assign(:critical_retrying, true)}

            {:error, reason} ->
              {:noreply, assign(socket, :error, "Retry failed: #{inspect(reason)}")}
          end
        end
      else
        case AnalysisOrchestrator.manual_retry_critical_modules(run.id, failed_critical) do
          {:ok, :retried} ->
            {:noreply,
             socket
             |> assign(:error, nil)
             |> assign(:critical_retrying, true)}

          {:error, reason} ->
            {:noreply, assign(socket, :error, "Retry failed: #{inspect(reason)}")}
        end
      end
    else
      {:noreply, socket}
    end
  end

  @impl true
  def handle_info({:worker_started, %{worker_key: key}}, socket) do
    {:noreply,
     assign(socket, :worker_statuses, Map.put(socket.assigns.worker_statuses, key, "running"))}
  end

  def handle_info({:worker_completed, %{worker_key: key, data: data}}, socket) do
    confidence = Map.get(data, "confidence_score") || Map.get(data, :confidence_score)
    statuses = Map.put(socket.assigns.worker_statuses, key, "completed")

    confidences =
      if confidence,
        do: Map.put(socket.assigns.worker_confidences, key, confidence),
        else: socket.assigns.worker_confidences

    {:noreply,
     socket
     |> assign(:worker_statuses, statuses)
     |> assign(:worker_confidences, confidences)
     |> assign(:completed_count, socket.assigns.completed_count + 1)}
  end

  def handle_info({:worker_completed, %{worker_key: key}}, socket) do
    # Fallback pattern without explicit data payload
    {:noreply,
     socket
     |> assign(:worker_statuses, Map.put(socket.assigns.worker_statuses, key, "completed"))
     |> assign(:completed_count, socket.assigns.completed_count + 1)}
  end

  def handle_info({:worker_failed, %{worker_key: key, reason: reason}}, socket) do
    {:noreply,
     socket
     |> assign(:worker_statuses, Map.put(socket.assigns.worker_statuses, key, "failed"))
     |> assign(:worker_details, Map.put(socket.assigns.worker_details, key, reason))
     |> assign(:completed_count, socket.assigns.completed_count + 1)}
  end

  def handle_info({:worker_failed, %{worker_key: key}}, socket) do
    {:noreply,
     socket
     |> assign(:worker_statuses, Map.put(socket.assigns.worker_statuses, key, "failed"))
     |> assign(:completed_count, socket.assigns.completed_count + 1)}
  end

  def handle_info(
        {:worker_retrying, %{worker_key: key, attempt: attempt, reason: reason}},
        socket
      ) do
    {:noreply,
     socket
     |> assign(:worker_statuses, Map.put(socket.assigns.worker_statuses, key, "retrying"))
     |> assign(
       :worker_details,
       Map.put(socket.assigns.worker_details, key, "Attempt ##{attempt}: #{reason}")
     )}
  end

  def handle_info({:analysis_state_changed, %{to: status}}, socket) do
    terminal_statuses =
      ~w(completed completed_with_warnings completed_with_partial_data failed timed_out cancelled)

    if status in terminal_statuses do
      {:noreply, push_navigate(socket, to: ~p"/analyze/#{socket.assigns.run.id}")}
    else
      {:noreply, socket}
    end
  end

  def handle_info({:analysis_complete, _}, socket) do
    {:noreply, push_navigate(socket, to: ~p"/analyze/#{socket.assigns.run.id}")}
  end

  def handle_info({:report_ready, %{run_id: run_id}}, socket) do
    {:noreply, push_navigate(socket, to: ~p"/analyze/#{run_id}")}
  end

  def handle_info({:worker_timed_out, %{worker_key: key, reason: _reason}}, socket) do
    {:noreply,
     socket
     |> assign(:worker_statuses, Map.put(socket.assigns.worker_statuses, key, "failed"))
     |> assign(:worker_details, Map.put(socket.assigns.worker_details, key, "Timed out"))
     |> assign(:completed_count, socket.assigns.completed_count + 1)}
  end

  def handle_info(
        {:critical_retry_started, %{retry_round: round, max_retries: max, modules: modules}},
        socket
      ) do
    # Reset statuses for modules being retried
    retried_keys = Enum.map(modules, & &1.worker_key)

    worker_statuses =
      Enum.reduce(retried_keys, socket.assigns.worker_statuses, fn key, acc ->
        Map.put(acc, key, "retrying")
      end)

    retried_details =
      Enum.reduce(modules, socket.assigns.worker_details, fn %{worker_key: key, reason: reason},
                                                             acc ->
        Map.put(acc, key, "Retrying (#{reason})")
      end)

    {:noreply,
     socket
     |> assign(:worker_statuses, worker_statuses)
     |> assign(:worker_details, retried_details)
     |> assign(:critical_retrying, true)
     |> assign(:critical_retry_round, round)
     |> assign(:critical_retry_max, max)
     |> assign(:critical_retry_modules, Enum.map(modules, & &1.worker_key))}
  end

  # Periodic refresh to ensure UI never gets permanently stuck
  def handle_info(:refresh_status, socket) do
    if socket.assigns.analyzing && socket.assigns.run do
      run = Analysis.get_run!(socket.assigns.run.id)

      terminal_statuses =
        ~w(completed completed_with_warnings completed_with_partial_data completed_partial failed timed_out cancelled)

      if run.status in terminal_statuses do
        schedule_refresh()
        {:noreply, push_navigate(socket, to: ~p"/analyze/#{run.id}")}
      else
        schedule_refresh()

        completed_count =
          Enum.count(run.worker_results || [], fn wr ->
            wr.status in ["completed", "failed", "partial", "timed_out"]
          end)

        worker_statuses =
          Enum.reduce(run.worker_results || [], socket.assigns.worker_statuses, fn wr, acc ->
            if wr.status in ["completed", "failed", "partial", "timed_out"] do
              Map.put(
                acc,
                wr.worker_key,
                if(wr.status == "partial", do: "completed", else: wr.status)
              )
            else
              acc
            end
          end)

        {:noreply,
         socket
         |> assign(:completed_count, completed_count)
         |> assign(:worker_statuses, worker_statuses)}
      end
    else
      schedule_refresh()
      {:noreply, socket}
    end
  end

  defp schedule_refresh do
    Process.send_after(self(), :refresh_status, 5_000)
  end

  @impl true
  def render(assigns) do
    assigns = assign(assigns, :worker_meta, @worker_meta)

    ~H"""
    <Layouts.app flash={@flash} current_user={@current_user}>
      <div class="min-h-[calc(100vh-9rem)] max-w-6xl mx-auto px-4 py-6">
        <%!-- Page Header --%>
        <div class="flex items-center justify-between mb-6">
          <div class="flex items-center gap-3">
            <div class="w-16 h-16 mb-4 rounded-xl  flex items-center justify-center shadow-lg">
              <img src={~p"/images/BSO_logo.jpeg"} alt="BSO Logo" class="w-10 h-10" />
            </div>
            <div>
              <h1 class="text-2xl font-bold">BSO Product Intelligence Platform</h1>
              <p class="text-xs text-base-content/50 mt-0.5">
                Banu Saeed Organics Product Hunter
              </p>
              <p class="text-xs text-base-content/50 mt-0.5">
                Pakistan Market Intelligence · 20-Module Enterprise Engine
              </p>
            </div>
          </div>
          <.link navigate="/analyze/history" class="btn btn-ghost btn-sm gap-2">
            ⏳ History
          </.link>
        </div>

        <%= if not @analyzing do %>
          <%!-- ── IDLE STATE ─────────────────────────────────────────────── --%>
          <div class="max-w-2xl mx-auto space-y-6">
            <%!-- Hero input card --%>
            <div class="card shadow-xl border border-base-300 bg-gradient-to-br from-base-200 to-base-300">
              <div class="card-body p-8">
                <div class="text-center mb-6">
                  <div class="text-5xl mb-3">🇵🇰</div>
                  <h2 class="text-xl font-bold">What product do you want to analyze?</h2>
                  <p class="text-sm text-base-content/50 mt-1">
                    Type any product name. We'll research the entire Pakistani market simultaneously.
                  </p>
                </div>

                <.form for={%{}} phx-submit="analyze">
                  <div class="relative">
                    <input
                      id="product-name-input"
                      type="text"
                      name="product_name"
                      value={@product_name}
                      placeholder="e.g. Pumpkin Seeds, Chia Seeds, Walnuts, Honey…"
                      class="input input-bordered input-lg w-full pr-36 focus:border-violet-500 focus:outline-none"
                      autocomplete="off"
                      autofocus
                    />
                    <button
                      type="submit"
                      class="btn btn-primary absolute right-2 top-1/2 -translate-y-1/2 gap-2"
                    >
                      🚀 Analyze Product
                    </button>
                  </div>

                  <%= if @error do %>
                    <div class="alert alert-error mt-3 py-2 text-sm">
                      ❌ {@error}
                    </div>
                  <% end %>
                </.form>

                <%!-- What we analyze --%>
                <div class="mt-6 pt-5 border-t border-base-300/60">
                  <p class="text-xs font-semibold text-base-content/40 uppercase tracking-wider mb-3">
                    20 Enterprise Modules
                  </p>
                  <div class="grid grid-cols-2 sm:grid-cols-3 gap-y-1.5 gap-x-3">
                    <%= for {_, emoji, label, _desc} <- @worker_meta do %>
                      <div class="flex items-center gap-1.5 text-xs text-base-content/60">
                        <span>{emoji}</span><span class="truncate"><%= label %></span>
                      </div>
                    <% end %>
                  </div>
                </div>
              </div>
            </div>

            <%!-- Recent analyses --%>
            <%= if length(@recent_runs) > 0 do %>
              <div>
                <h3 class="text-xs font-semibold text-base-content/40 uppercase tracking-wider mb-3">
                  Recent Analyses
                </h3>
                <div class="space-y-2">
                  <%= for run <- @recent_runs do %>
                    <.link
                      navigate={
                        if run.status in [
                             "completed",
                             "completed_partial",
                             "completed_with_warnings",
                             "completed_with_partial_data"
                           ],
                           do: ~p"/analyze/#{run.id}",
                           else: "#"
                      }
                      class="flex items-center gap-3 p-3 rounded-xl bg-base-200 border border-base-300 hover:bg-base-300 transition-colors group"
                    >
                      <div class="w-9 h-9 rounded-lg bg-gradient-to-br from-violet-100 to-indigo-100 dark:from-violet-900/30 dark:to-indigo-900/30 flex items-center justify-center shrink-0">
                        📊
                      </div>
                      <div class="flex-1 min-w-0">
                        <p class="font-medium text-sm truncate group-hover:text-violet-600 transition-colors">
                          {run.product_name}
                        </p>
                        <p class="text-xs text-base-content/40">
                          v{run.version} · {Calendar.strftime(run.inserted_at, "%d %b %Y")}
                        </p>
                      </div>
                      <div class="flex items-center gap-2 shrink-0">
                        <%= if run.report && run.report.overall_score do %>
                          <span class={score_badge_class(run.report.overall_score)}>
                            {run.report.overall_score}%
                          </span>
                        <% end %>
                        <span class={run_status_class(run.status)}>
                          {String.replace(String.capitalize(run.status), "_", " ")}
                        </span>
                      </div>
                    </.link>
                  <% end %>
                </div>
              </div>
            <% end %>
          </div>
        <% else %>
          <%!-- ── ANALYZING STATE ───────────────────────────────────────────── --%>
          <div class="max-w-3xl mx-auto space-y-5">
            <%!-- Progress header --%>
            <div class="card bg-gradient-to-r from-violet-600 to-indigo-600 text-white shadow-xl">
              <div class="card-body p-6">
                <div class="flex items-start justify-between gap-4 mb-4">
                  <div>
                    <div class="flex items-center gap-2 mb-1">
                      <span class="loading loading-spinner loading-xs opacity-80"></span>
                      <span class="text-white/80 text-xs font-medium uppercase tracking-wide">
                        Acquisition & Verification Layer Active
                      </span>
                    </div>
                    <h2 class="text-2xl font-bold">{@product_name}</h2>
                    <p class="text-violet-200 text-xs mt-0.5">
                      🇵🇰 Pakistan Market · Real-time parallel processing
                    </p>
                  </div>
                  <div class="text-right shrink-0">
                    <div class="text-4xl font-black">
                      {@completed_count}<span class="text-2xl font-semibold text-violet-200">/20</span>
                    </div>
                    <div class="text-violet-200 text-xs">modules complete</div>
                  </div>
                </div>
                <div class="w-full bg-white/20 rounded-full h-2.5">
                  <div
                    class="h-2.5 bg-white rounded-full transition-all duration-700"
                    style={"width: #{min(100, round(@completed_count / 20 * 100))}%"}
                  />
                </div>
                <div class="flex justify-between text-white/60 text-xs mt-1.5">
                  <span>Engaging DuckDuckGo, Serper, Daraz, and custom wholesale crawlers…</span>
                  <span>{min(100, round(@completed_count / 20 * 100))}%</span>
                </div>
              </div>
            </div>

            <%!-- Worker grid --%>
            <div class="grid sm:grid-cols-2 lg:grid-cols-3 gap-3">
              <%= for {key, emoji, label, desc} <- @worker_meta do %>
                <% status = Map.get(@worker_statuses, key, "pending") %>
                <% detail = Map.get(@worker_details, key) %>
                <% confidence = Map.get(@worker_confidences, key) %>
                <div class={worker_card_class(status)}>
                  <div class="flex items-start gap-2.5 p-3.5">
                    <div class={worker_icon_class(status)}>
                      <span class="text-base leading-none">{emoji}</span>
                    </div>
                    <div class="flex-1 min-w-0">
                      <div class="flex items-center justify-between gap-1">
                        <p class="font-semibold text-xs truncate">{label}</p>
                        <div class="flex items-center gap-1 shrink-0">
                          <%= if status == "completed" && confidence do %>
                            <span class="badge badge-outline badge-xs text-violet-600">
                              {confidence}% conf
                            </span>
                          <% end %>
                          <span class={worker_badge_class(status)}>{status_label(status)}</span>
                        </div>
                      </div>
                      <p class="text-xs text-base-content/50 mt-0.5 leading-snug">{desc}</p>
                      <%= if detail do %>
                        <p
                          class="text-[10px] text-error/80 mt-1 italic leading-tight truncate"
                          title={detail}
                        >
                          {detail}
                        </p>
                      <% end %>
                    </div>
                  </div>
                </div>
              <% end %>
            </div>

            <%!-- Cancel / reset --%>
            <div class="text-center space-y-3">
              <%= if @critical_retrying do %>
                <div class="inline-flex items-center gap-2 px-4 py-2 rounded-xl bg-amber-50 dark:bg-amber-900/20 border border-amber-300 dark:border-amber-700 text-amber-700 dark:text-amber-300 text-sm">
                  <span class="loading loading-spinner loading-xs"></span>
                  <span>
                    Retrying critical modules (round {@critical_retry_round}/{@critical_retry_max})…
                  </span>
                </div>
              <% end %>
              <div class="flex items-center justify-center gap-3">
                <%= if not @critical_retrying and has_failed_critical_modules?(@worker_statuses, @worker_confidences) do %>
                  <button
                    phx-click="retry_critical"
                    class="btn btn-warning btn-sm gap-2"
                  >
                    🔄 Retry Failed Critical Modules
                  </button>
                <% end %>
                <button phx-click="reset" class="btn btn-ghost btn-sm text-base-content/40">
                  Cancel and start over
                </button>
              </div>
            </div>
          </div>
        <% end %>
      </div>
    </Layouts.app>
    """
  end

  # ── Private helpers ────────────────────────────────────────────────────────

  defp worker_card_class("pending"),
    do: "rounded-xl bg-base-200 border border-base-300 opacity-60"

  defp worker_card_class("running"),
    do:
      "rounded-xl bg-violet-50 dark:bg-violet-900/20 border border-violet-300 dark:border-violet-700 shadow-sm animate-pulse"

  defp worker_card_class("completed"),
    do:
      "rounded-xl bg-emerald-50 dark:bg-emerald-900/20 border border-emerald-300 dark:border-emerald-700 shadow-sm"

  defp worker_card_class("retrying"),
    do:
      "rounded-xl bg-amber-50 dark:bg-amber-900/10 border border-amber-300 dark:border-amber-700 shadow-sm animate-pulse"

  defp worker_card_class("failed"),
    do:
      "rounded-xl bg-red-50 dark:bg-red-900/20 border border-red-300 dark:border-red-700 shadow-sm"

  defp worker_card_class("timed_out"),
    do:
      "rounded-xl bg-red-50 dark:bg-red-900/20 border border-red-300 dark:border-red-700 shadow-sm"

  defp worker_card_class(_), do: "rounded-xl bg-base-200 border border-base-300"

  defp worker_icon_class("pending"),
    do: "w-8 h-8 rounded-lg bg-base-300 flex items-center justify-center shrink-0"

  defp worker_icon_class("running"),
    do:
      "w-8 h-8 rounded-lg bg-violet-100 dark:bg-violet-800/40 flex items-center justify-center shrink-0"

  defp worker_icon_class("completed"),
    do:
      "w-8 h-8 rounded-lg bg-emerald-100 dark:bg-emerald-800/40 flex items-center justify-center shrink-0"

  defp worker_icon_class("retrying"),
    do:
      "w-8 h-8 rounded-lg bg-amber-100 dark:bg-amber-800/40 flex items-center justify-center shrink-0"

  defp worker_icon_class("failed"),
    do:
      "w-8 h-8 rounded-lg bg-red-100 dark:bg-red-800/40 flex items-center justify-center shrink-0"

  defp worker_icon_class("timed_out"),
    do:
      "w-8 h-8 rounded-lg bg-red-100 dark:bg-red-800/40 flex items-center justify-center shrink-0"

  defp worker_icon_class(_),
    do: "w-8 h-8 rounded-lg bg-base-300 flex items-center justify-center shrink-0"

  defp worker_badge_class("pending"), do: "badge badge-xs badge-ghost"
  defp worker_badge_class("running"), do: "badge badge-xs badge-warning"
  defp worker_badge_class("completed"), do: "badge badge-xs badge-success"
  defp worker_badge_class("retrying"), do: "badge badge-xs badge-warning"
  defp worker_badge_class("failed"), do: "badge badge-xs badge-error"
  defp worker_badge_class("timed_out"), do: "badge badge-xs badge-error"
  defp worker_badge_class(_), do: "badge badge-xs badge-ghost"

  defp status_label("pending"), do: "Pending"
  defp status_label("running"), do: "Running…"
  defp status_label("completed"), do: "Done ✓"
  defp status_label("retrying"), do: "Retrying"
  defp status_label("failed"), do: "Failed"
  defp status_label("timed_out"), do: "Timed Out"
  defp status_label(_), do: "—"

  defp score_badge_class(score) when score >= 80, do: "badge badge-sm badge-success font-bold"
  defp score_badge_class(score) when score >= 60, do: "badge badge-sm badge-warning font-bold"
  defp score_badge_class(_), do: "badge badge-sm badge-error font-bold"

  defp run_status_class("completed"), do: "badge badge-sm badge-success"
  defp run_status_class("completed_partial"), do: "badge badge-sm badge-warning"
  defp run_status_class("completed_with_warnings"), do: "badge badge-sm badge-warning"
  defp run_status_class("completed_with_partial_data"), do: "badge badge-sm badge-warning"
  defp run_status_class("running"), do: "badge badge-sm badge-warning animate-pulse"
  defp run_status_class("failed"), do: "badge badge-sm badge-error"
  defp run_status_class("timed_out"), do: "badge badge-sm badge-error"
  defp run_status_class("cancelled"), do: "badge badge-sm badge-ghost"
  defp run_status_class(_), do: "badge badge-sm badge-ghost"

  defp has_failed_critical_modules?(worker_statuses, worker_confidences) do
    AnalysisOrchestrator.critical_modules()
    |> Enum.any?(fn {key, threshold} ->
      status = Map.get(worker_statuses, key)
      confidence = Map.get(worker_confidences, key)

      status in ["failed", "timed_out"] or
        (status == "completed" and is_integer(confidence) and confidence < threshold)
    end)
  end
end
