defmodule Pip.Analysis do
  @moduledoc """
  The Analysis bounded context.

  Orchestrates the AI-powered product intelligence pipeline through
  the AnalysisOrchestrator state machine.

  ## Flow
  1. User calls `start_analysis/2` with a product name.
  2. An `AnalysisRun` record is created with total_workers = 20.
  3. Orchestrator transitions through states: idle → queued → preparing → searching
  4. Workers 01–17 are enqueued IN PARALLEL in the `:analysis` Oban queue.
  5. A global timeout checker is scheduled for 15 minutes.
  6. As parallel workers finish, orchestrator checks if all 17 are done.
  7. Once all 17 are done, Module 18 (SWOT) is enqueued.
  8. Module 18 triggers Module 19 (AI Recommendation).
  9. Module 19 triggers Module 20 (Final Product Intelligence Engine).
  10. Module 20 compiles everything, saves the report, and broadcasts `:report_ready`.
  11. Orchestrator finalizes the analysis and sets terminal status.
  """

  import Ecto.Query, warn: false
  require Logger

  alias Pip.Repo
  alias Pip.Catalog

  alias Pip.Analysis.{
    AnalysisRun,
    WorkerResult,
    IntelligenceReport,
    MarketIntelligenceSnapshot,
    SupplierResult,
    CompetitorResult,
    ProfileImporter,
    AnalysisOrchestrator
  }

  alias Pip.DecisionEngine
  alias Pip.MarketIntelligence.{IntelligenceScore, SearchOrchestrator}

  # All 20 workers sequence
  @worker_sequence [
    "identify_product",
    "internet_search",
    "google_shopping",
    "ecommerce_search",
    "organic_stores",
    "competitor_analysis",
    "supplier_discovery",
    "manufacturer_discovery",
    "wholesale_market",
    "pricing_analysis",
    "google_trends",
    "market_demand",
    "customer_analysis",
    "storage_analysis",
    "packaging_analysis",
    "risk_analysis",
    "profitability_estimation",
    "swot_generation",
    "ai_recommendation",
    "final_intelligence"
  ]

  # Parallel acquisition workers (01 - 17)
  @parallel_workers AnalysisOrchestrator.parallel_workers()

  # ── Public API ─────────────────────────────────────────────────────────────

  @doc """
  Starts a new analysis run for `product_name`.
  """
  def start_analysis(product_name, user_id) when is_binary(product_name) do
    product_name = String.trim(product_name)

    if product_name == "" do
      {:error, "Product name cannot be blank"}
    else
      # Determine version (re-analysis support)
      version =
        from(r in AnalysisRun,
          where: fragment("lower(?)", r.product_name) == ^String.downcase(product_name),
          select: count(r.id)
        )
        |> Repo.one()
        |> then(&(&1 + 1))

      Repo.transaction(fn ->
        {:ok, run} =
          %AnalysisRun{}
          |> AnalysisRun.changeset(%{
            product_name: product_name,
            status: "running",
            triggered_by: user_id,
            total_workers: 20,
            version: version,
            started_at: DateTime.utc_now(),
            analysis_data: %{
              search_plan: SearchOrchestrator.build_search_plan(product_name),
              search_mode: "enterprise_orchestrator",
              source_count: 30,
              research_depth: "very_deep",
              no_hard_limit: true
            }
          })
          |> Repo.insert()

        # Create placeholder rows for all 20 workers
        for {key, index} <- Enum.with_index(@worker_sequence, 1) do
          %WorkerResult{}
          |> WorkerResult.changeset(%{
            run_id: run.id,
            worker_key: key,
            module_number: index,
            status: "pending"
          })
          |> Repo.insert!()
        end

        # Enqueue ALL 17 parallel workers simultaneously
        for key <- @parallel_workers do
          %{run_id: run.id, product_name: product_name, worker_key: key}
          |> Pip.Analysis.Workers.AnalysisDispatchWorker.new()
          |> Oban.insert!()
        end

        # Schedule Global Timeout for 15 minutes in the future
        %{run_id: run.id, product_name: product_name, worker_key: "timeout_checker"}
        |> Pip.Analysis.Workers.AnalysisDispatchWorker.new(
          scheduled_at:
            DateTime.add(
              DateTime.utc_now(),
              AnalysisOrchestrator.global_timeout_minutes(),
              :minute
            )
        )
        |> Oban.insert!()

        Logger.info("20-Module Parallel Analysis started",
          product_name: product_name,
          run_id: run.id,
          version: version
        )

        run
      end)
    end
  end

  @doc "Gets a run by ID, with worker_results and report preloaded."
  def get_run!(id) do
    Repo.get!(AnalysisRun, id)
    |> Repo.preload([:worker_results, :report])
  end

  @doc "Lists all runs, newest first."
  def list_runs(opts \\ []) do
    limit = Keyword.get(opts, :limit, 20)

    from(r in AnalysisRun,
      order_by: [desc: r.inserted_at],
      limit: ^limit,
      preload: [:report]
    )
    |> Repo.all()
  end

  @doc "Gets the latest run for a product name."
  def latest_run_for(product_name) do
    from(r in AnalysisRun,
      where: fragment("lower(?)", r.product_name) == ^String.downcase(product_name),
      order_by: [desc: r.version],
      limit: 1,
      preload: [:worker_results, :report]
    )
    |> Repo.one()
  end

  @doc "Gets a run with full preloads."
  def get_run_with_report!(id) do
    Repo.get!(AnalysisRun, id)
    |> Repo.preload([:worker_results, :report, :market_intelligence_snapshot])
  end

  @doc "Lists market intelligence snapshots, newest first."
  def list_market_intelligence_snapshots(opts \\ []) do
    limit = Keyword.get(opts, :limit, 12)

    from(s in MarketIntelligenceSnapshot,
      order_by: [desc: s.inserted_at],
      limit: ^limit
    )
    |> Repo.all()
  end

  @doc "Lists market intelligence snapshots for a product name."
  def list_market_intelligence_snapshots_for_product(product_name, opts \\ []) do
    limit = Keyword.get(opts, :limit, 10)

    from(s in MarketIntelligenceSnapshot,
      where: fragment("lower(?)", s.product_name) == ^String.downcase(product_name),
      order_by: [desc: s.inserted_at],
      limit: ^limit
    )
    |> Repo.all()
  end

  @doc "Gets the snapshot for a specific run, if available."
  def get_market_intelligence_snapshot_for_run(run_id) do
    Repo.get_by(MarketIntelligenceSnapshot, run_id: run_id)
  end

  @doc "Lists supplier results for a run."
  def list_supplier_results(run_id) do
    from(sr in SupplierResult, where: sr.run_id == ^run_id, order_by: [desc: sr.inserted_at])
    |> Repo.all()
  end

  @doc "Lists competitor results for a run."
  def list_competitor_results(run_id) do
    from(cr in CompetitorResult, where: cr.run_id == ^run_id, order_by: [desc: cr.inserted_at])
    |> Repo.all()
  end

  @doc "Re-analyzes a product by name (creates a new versioned run)."
  def re_analyze(product_name, user_id) when is_binary(product_name) do
    start_analysis(product_name, user_id)
  end

  @doc """
  Creates a catalog product from a completed analysis run and links them.
  """
  def create_product_from_run(run_id, user) do
    run = get_run_with_report!(run_id)

    cond do
      run.product_id ->
        {:error, "Analysis already linked to a product"}

      is_nil(run.report) ->
        {:error, "Analysis report not ready yet"}

      true ->
        report = run.report
        brand = extract_brand(report)
        product_type = map_product_type(report.product_type)
        sku = generate_sku(run.product_name, report.category)

        with {:ok, category_id} <- resolve_category_id(report),
             {:ok, product} <-
               Catalog.create_product(
                 %{
                   "name" => run.product_name,
                   "category_id" => category_id,
                   "description" => report.executive_summary,
                   "brand" => brand,
                   "product_type" => product_type,
                   "sku" => sku,
                   "origin_country" => "Pakistan",
                   "created_by" => user.id
                 },
                 user
               ),
             {:ok, linked_run} <- link_run_to_product(run, product.id),
             {:ok, _profile} <- ProfileImporter.import_from_run(linked_run, product.id, user.id),
             {:ok, _score} <- DecisionEngine.calculate_from_analysis(product.id, user.id) do
          {:ok, product}
        end
    end
  end

  @doc "Links an analysis run to an existing catalog product."
  def link_run_to_product(%AnalysisRun{} = run, product_id) do
    run
    |> AnalysisRun.changeset(%{product_id: product_id})
    |> Repo.update()
  end

  @doc "Updates a worker result — called by each worker on complete/fail."
  def update_worker_result(run_id, worker_key, attrs) do
    case Repo.get_by(WorkerResult, run_id: run_id, worker_key: worker_key) do
      nil ->
        Logger.error("WorkerResult not found", run_id: run_id, worker_key: worker_key)
        {:error, :not_found}

      result ->
        result
        |> WorkerResult.changeset(attrs)
        |> Repo.update()
    end
  end

  @doc "Increments completed_workers on the run."
  def mark_worker_completed(run_id, :success) do
    from(r in AnalysisRun, where: r.id == ^run_id)
    |> Repo.update_all(inc: [completed_workers: 1])
  end

  def mark_worker_completed(run_id, :failure) do
    from(r in AnalysisRun, where: r.id == ^run_id)
    |> Repo.update_all(inc: [completed_workers: 1, failed_workers: 1])
  end

  @doc "Checks if all 17 parallel workers are done, and triggers SWOT (18)."
  def check_and_trigger_next_stage(run_id) do
    AnalysisOrchestrator.check_parallel_completion(run_id)
  end

  @doc "Handles timeout by marking unfinished workers as timed out."
  def handle_timeout(run_id) do
    AnalysisOrchestrator.handle_global_timeout(run_id)
  end

  @doc "Saves the final intelligence report."
  def save_report(attrs) do
    %IntelligenceReport{}
    |> IntelligenceReport.changeset(attrs)
    |> Repo.insert(
      on_conflict: {:replace_all_except, [:id, :inserted_at]},
      conflict_target: [:run_id]
    )
  end

  @doc "Captures a persisted snapshot and structured supplier/competitor records for a run."
  def capture_historical_snapshot(run_id, attrs, worker_results) when is_binary(run_id) do
    Repo.transaction(fn ->
      snapshot_attrs = %{
        run_id: run_id,
        product_name: Map.get(attrs, :product_name) || Map.get(attrs, "product_name"),
        score_overall: Map.get(attrs, :overall_score) || Map.get(attrs, "overall_score"),
        score_demand: Map.get(attrs, :demand_score) || Map.get(attrs, "demand_score"),
        score_competition:
          Map.get(attrs, :competition_score) || Map.get(attrs, "competition_score"),
        score_supplier: Map.get(attrs, :supplier_score) || Map.get(attrs, "supplier_score"),
        score_availability:
          Map.get(attrs, :availability_score) || Map.get(attrs, "availability_score"),
        score_trend: Map.get(attrs, :trend_score) || Map.get(attrs, "trend_score"),
        confidence_score: Map.get(attrs, :confidence_score) || Map.get(attrs, "confidence_score"),
        recommendation: Map.get(attrs, :recommendation) || Map.get(attrs, "recommendation"),
        snapshot_data: %{
          attrs: attrs,
          worker_results: worker_results
        }
      }

      {:ok, snapshot} =
        %MarketIntelligenceSnapshot{}
        |> MarketIntelligenceSnapshot.changeset(snapshot_attrs)
        |> Repo.insert(
          on_conflict: {:replace_all_except, [:id, :inserted_at]},
          conflict_target: [:run_id]
        )

      persist_supplier_results(run_id, worker_results)
      persist_competitor_results(run_id, worker_results)

      snapshot
    end)
  end

  @doc "Builds an enterprise-grade search plan for a product."
  def build_search_plan(product_name) when is_binary(product_name) do
    SearchOrchestrator.build_search_plan(product_name)
  end

  @doc "Calculates the normalized product intelligence score from structured signals."
  def calculate_intelligence_score(inputs) do
    IntelligenceScore.calculate(inputs)
  end

  @doc "PubSub topic for a specific run."
  def topic(run_id), do: "analysis:#{run_id}"

  @doc "Broadcast a progress event to the run's subscribers."
  def broadcast(run_id, event, payload \\ %{}) do
    Phoenix.PubSub.broadcast(Pip.PubSub, topic(run_id), {event, payload})
  end

  @doc "Enqueue the next worker in sequence for a run, if any."
  def enqueue_next(run_id, current_key) do
    seq = @worker_sequence

    case Enum.find_index(seq, fn k -> k == current_key end) do
      nil ->
        {:error, :unknown_worker}

      idx ->
        next_idx = idx + 1

        if next_idx < length(seq) do
          next_key = Enum.at(seq, next_idx)

          %{
            run_id: run_id,
            product_name: Repo.get!(AnalysisRun, run_id).product_name,
            worker_key: next_key
          }
          |> Pip.Analysis.Workers.AnalysisDispatchWorker.new()
          |> Oban.insert()
        else
          {:ok, :no_more_workers}
        end
    end
  end

  # ── Private ────────────────────────────────────────────────────────────────

  defp persist_supplier_results(run_id, worker_results) do
    suppliers =
      worker_results
      |> Map.get("supplier_discovery", %{})
      |> Map.get("notable_suppliers", [])

    Enum.each(suppliers, fn supplier ->
      %SupplierResult{}
      |> SupplierResult.changeset(%{
        run_id: run_id,
        company_name: supplier["company"] || supplier[:company],
        company_type: supplier["type"] || supplier[:type],
        location: supplier["location"] || supplier[:location],
        source_url: supplier["source_url"] || supplier[:source_url],
        signals: supplier
      })
      |> Repo.insert()
    end)
  end

  defp persist_competitor_results(run_id, worker_results) do
    competitors =
      worker_results
      |> Map.get("competitor_analysis", %{})
      |> Map.get("market_leaders", [])

    Enum.each(competitors, fn competitor ->
      %CompetitorResult{}
      |> CompetitorResult.changeset(%{
        run_id: run_id,
        competitor_name: competitor["name"] || competitor[:name],
        positioning: competitor["positioning"] || competitor[:positioning],
        market_share: competitor["market_share"] || competitor[:market_share],
        signals: competitor
      })
      |> Repo.insert()
    end)
  end

  defp resolve_category_id(%IntelligenceReport{} = report) do
    import Ecto.Query

    case find_category_by_name(report.subcategory) || find_category_by_name(report.category) do
      nil ->
        case Repo.one(
               from c in Pip.Catalog.ProductCategory,
                 where: c.level == 1,
                 order_by: c.sort_order,
                 limit: 1
             ) do
          nil -> {:error, "No product categories found — run seeds first"}
          cat -> {:ok, cat.id}
        end

      cat ->
        {:ok, cat.id}
    end
  end

  defp find_category_by_name(nil), do: nil
  defp find_category_by_name(""), do: nil

  defp find_category_by_name(name) do
    import Ecto.Query

    Repo.one(
      from c in Pip.Catalog.ProductCategory,
        where: fragment("lower(?)", c.name) == ^String.downcase(name),
        limit: 1
    )
  end

  defp extract_brand(report) do
    # Try to extract brand from full_report_data (results_map)
    results_map = report.full_report_data || %{}

    # Check ecommerce_search listings first
    brand =
      case get_in(results_map, ["ecommerce_search", "market_listings"]) do
        [first_listing | _] when is_map(first_listing) ->
          first_listing["brand"] || first_listing[:brand]

        _ ->
          nil
      end

    brand ||
      get_in(results_map, ["ecommerce_search", "top_brands_pakistan"])
      |> case do
        [top_brand | _] when is_binary(top_brand) -> top_brand
        _ -> nil
      end
  end

  # Maps string product_type from analysis to Product Ecto.Enum atom
  defp map_product_type(nil), do: :physical
  defp map_product_type(""), do: :physical

  defp map_product_type(type) do
    type = String.downcase(type)

    cond do
      String.contains?(type, "digital") || String.contains?(type, "software") ->
        :digital

      String.contains?(type, "service") ->
        :service

      String.contains?(type, "bundle") ->
        :bundle

      String.contains?(type, "physical") ||
        String.contains?(type, "raw food") ||
        String.contains?(type, "organic") ||
        String.contains?(type, "processed") ||
          String.contains?(type, "commodity") ->
        :physical

      true ->
        :physical
    end
  end

  defp generate_sku(product_name, category) do
    prefix =
      category
      |> String.slice(0, 3)
      |> String.upcase()

    name_part =
      product_name
      |> String.slice(0, 4)
      |> String.upcase()

    timestamp = DateTime.utc_now() |> DateTime.to_unix(:second) |> Integer.mod(99999)

    "#{prefix}-#{name_part}-#{timestamp}"
  end
end
