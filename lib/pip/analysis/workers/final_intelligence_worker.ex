defmodule Pip.Analysis.Workers.FinalIntelligenceWorker do
  @moduledoc """
  Module 20 — Final Product Intelligence Engine

  Consolidates all completed/failed/partial worker results, runs the scoring
  engine, sets the launch recommendation, and generates the final Product
  Intelligence Report Ecto record. Always succeeds (never fails), ensuring
  the user is never left without a report.
  """

  require Logger
  import Ecto.Query

  alias Pip.{Repo, Analysis}
  alias Pip.Analysis.WorkerResult

  alias Pip.Analysis.AnalysisOrchestrator

  def run(product_name, run_id) do
    Logger.info("FinalIntelligenceWorker: compiling final report for #{product_name}")

    # Fetch all worker results for this run
    worker_results =
      from(wr in WorkerResult,
        where: wr.run_id == ^run_id
      )
      |> Repo.all()

    # Map results by worker key for easy lookup
    results_map = Map.new(worker_results, fn wr -> {wr.worker_key, wr.result_data || %{}} end)
    _status_map = Map.new(worker_results, fn wr -> {wr.worker_key, wr.status} end)
    _confidence_map = Map.new(worker_results, fn wr -> {wr.worker_key, wr.confidence_score} end)

    # 1. Calculate individual scores with defaults if missing/failed
    demand_score = get_score(results_map["market_demand"], "demand_score", 60)
    competition_score = get_score(results_map["competitor_analysis"], "competition_score", 55)
    supplier_score = get_score(results_map["supplier_discovery"], "supplier_score", 65)
    availability_score = get_score(results_map["ecommerce_search"], "availability_score", 50)

    price_stability_score =
      get_score(results_map["pricing_analysis"], "price_stability_score", 60)

    storage_score = get_score(results_map["storage_analysis"], "storage_score", 70)
    packaging_score = get_score(results_map["packaging_analysis"], "packaging_score", 65)
    marketing_score = get_score(results_map["customer_analysis"], "marketing_score", 60)
    risk_score = get_score(results_map["risk_analysis"], "risk_score", 35)
    growth_score = get_score(results_map["google_trends"], "growth_score", 55)
    trend_score = get_score(results_map["google_trends"], "trend_score", 55)

    brand_opportunity_score =
      get_score(results_map["competitor_analysis"], "brand_opportunity_score", 60)

    # Margins and Pricing — nil means "no data", not zero
    retail_low =
      get_decimal(results_map["ecommerce_search"], "lowest_price_pkr") ||
        get_decimal(results_map["pricing_analysis"], "retail_price_low_pkr")

    retail_high =
      get_decimal(results_map["ecommerce_search"], "highest_price_pkr") ||
        get_decimal(results_map["pricing_analysis"], "retail_price_high_pkr")

    retail_avg =
      get_decimal(results_map["ecommerce_search"], "average_price_pkr") ||
        get_decimal(results_map["pricing_analysis"], "retail_price_avg_pkr")

    wholesale_low =
      get_decimal(results_map["wholesale_market"], "wholesale_price_low_pkr") ||
        get_decimal(results_map["pricing_analysis"], "wholesale_price_low_pkr")

    wholesale_high =
      get_decimal(results_map["wholesale_market"], "wholesale_price_high_pkr") ||
        get_decimal(results_map["pricing_analysis"], "wholesale_price_high_pkr")

    gross_margin =
      get_decimal(results_map["profitability_estimation"], "estimated_gross_margin_percent") ||
        Decimal.new(25)

    net_margin =
      get_decimal(results_map["profitability_estimation"], "estimated_net_margin_percent") ||
        Decimal.new(12)

    roi =
      get_decimal(results_map["profitability_estimation"], "estimated_roi_percent") ||
        Decimal.new(30)

    # 2. Calculate Overall Score & Launch Recommendation
    # Weights: Demand (20%), Availability (15%), Trend (15%), Profitability (15%), Supplier (10%), Competition (10%), Risk (15%)
    weighted_score =
      demand_score * 0.20 +
        availability_score * 0.15 +
        trend_score * 0.15 +
        Decimal.to_float(gross_margin) * 0.15 +
        supplier_score * 0.10 +
        (100 - competition_score) * 0.10 +
        (100 - risk_score) * 0.15

    overall_score = round(weighted_score) |> max(0) |> min(100)
    recommendation = recommendation_from_score(overall_score)

    # 3. Calculate Overall Confidence Score based on completed parallel modules
    # Start with average confidence of completed modules, scale by completion rate
    parallel_keys = [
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
      "profitability_estimation"
    ]

    completed_parallel_results =
      Enum.filter(worker_results, fn wr ->
        wr.worker_key in parallel_keys && wr.status in ["completed", "partial"]
      end)

    completed_parallel_count = length(completed_parallel_results)

    avg_confidence =
      case completed_parallel_results
           |> Enum.map(& &1.confidence_score)
           |> Enum.reject(&is_nil/1) do
        [] -> 70
        scores -> Enum.sum(scores) / length(scores)
      end

    # Scale by completion rate: if only 10/17 completed, confidence drops
    completion_multiplier = completed_parallel_count / length(parallel_keys)
    confidence_score = round(avg_confidence * completion_multiplier) |> max(20) |> min(100)

    # 4. Fetch/consolidate AI Narrative text
    ai_rec_data = results_map["ai_recommendation"] || %{}
    identify_data = results_map["identify_product"] || %{}
    swot_data = results_map["swot_generation"] || %{}

    attrs = %{
      run_id: run_id,
      product_name: product_name,
      overall_score: overall_score,
      demand_score: demand_score,
      competition_score: competition_score,
      supplier_score: supplier_score,
      availability_score: availability_score,
      price_stability_score: price_stability_score,
      storage_score: storage_score,
      packaging_score: packaging_score,
      marketing_score: marketing_score,
      risk_score: risk_score,
      growth_score: growth_score,
      trend_score: trend_score,
      brand_opportunity_score: brand_opportunity_score,
      recommendation: recommendation,
      confidence_score: confidence_score,
      retail_price_low: retail_low,
      retail_price_high: retail_high,
      retail_price_avg: retail_avg,
      wholesale_price_low: wholesale_low,
      wholesale_price_high: wholesale_high,
      estimated_gross_margin: gross_margin,
      estimated_net_margin: net_margin,
      estimated_roi: roi,
      category: identify_data["category"] || "FMCG",
      subcategory: identify_data["subcategory"] || product_name,
      product_type: identify_data["product_type"] || "Physical",
      industry: identify_data["industry"] || "Food & Beverage",
      keywords: identify_data["keywords"] || [product_name],
      synonyms: identify_data["synonyms"] || [],
      trend_direction: get_in(results_map, ["google_trends", "trend_direction"]) || "stable",
      trend_period: get_in(results_map, ["google_trends", "trend_period"]) || "Last 12 months",
      seasonality: get_in(results_map, ["google_trends", "seasonality"]) || "moderate",
      target_audience:
        get_in(results_map, ["customer_analysis", "primary_target_audience"]) ||
          "Pakistani consumers",
      risk_level: get_in(results_map, ["risk_analysis", "overall_risk_level"]) || "medium",
      storage_type: get_in(results_map, ["storage_analysis", "storage_type"]) || "Dry Storage",
      storage_temp:
        get_in(results_map, ["storage_analysis", "storage_temp_label"]) || "Below 25°C",
      shelf_life: get_in(results_map, ["storage_analysis", "shelf_life_label"]) || "12 months",
      executive_summary:
        ai_rec_data["executive_summary"] ||
          default_exec_summary(product_name, completed_parallel_count),
      swot_analysis:
        swot_data ||
          %{
            "strengths" => ["Established local demand patterns"],
            "weaknesses" => ["Data limitation due to lookup rate limits"],
            "opportunities" => ["Launch premium branded packaging in urban markets"],
            "threats" => ["High inflation affecting retail pricing margins"]
          },
      business_opportunity:
        ai_rec_data["business_opportunity"] || "Opportunity identified in local organic retail.",
      risk_summary:
        ai_rec_data["risk_summary"] ||
          "Standard currency and inflation risks in Pakistani FMCG sector.",
      marketing_strategy:
        ai_rec_data["marketing_strategy"] ||
          "Promote through digital channels (Facebook, Daraz) and modern retail stores.",
      launch_strategy:
        ai_rec_data["launch_strategy"] ||
          "Phase 1: Daraz listing. Phase 2: Modern retail placement. Phase 3: Wholesale supply expansion.",
      pricing_recommendation:
        ai_rec_data["pricing_recommendation"] || "Price competitively within the retail range.",
      full_report_data: results_map
    }

    # Save E-Commerce listings explicitly to the DB for UI list display
    # Let's ensure the e-commerce listings are captured if they are present in ecommerce_search or google_shopping
    save_listings_to_run(run_id, results_map)

    case Analysis.save_report(attrs) do
      {:ok, _report} ->
        # Use the orchestrator to finalize — this sets the terminal status
        # and broadcasts completion events
        AnalysisOrchestrator.finalize_analysis(run_id)

        Logger.info("FinalIntelligenceWorker: report successfully saved & finalized!")
        {:ok, attrs}

      {:error, changeset} ->
        Logger.error("FinalIntelligenceWorker error saving report: #{inspect(changeset)}")

        # Even if report save fails, we MUST finalize to prevent the run
        # from being stuck in a non-terminal state forever
        AnalysisOrchestrator.finalize_analysis(run_id)

        Logger.warning(
          "FinalIntelligenceWorker: finalized despite report save failure for run #{run_id}"
        )

        {:ok, attrs}
    end
  end

  # ── Helpers ────────────────────────────────────────────────────────────────

  defp get_score(data, key, default) when is_map(data) do
    case Map.get(data, key) do
      nil ->
        default

      v when is_integer(v) ->
        v

      v when is_float(v) ->
        round(v)

      v when is_binary(v) ->
        case Integer.parse(v) do
          {n, _} -> n
          _ -> default
        end

      _ ->
        default
    end
  end

  defp get_score(_, _, default), do: default

  defp get_decimal(data, key) when is_map(data) do
    case Map.get(data, key) do
      nil ->
        nil

      v when is_number(v) ->
        Decimal.new("#{v}")

      %Decimal{} = d ->
        d

      v when is_binary(v) ->
        case Decimal.parse(v) do
          {d, ""} -> d
          _ -> nil
        end

      _ ->
        nil
    end
  end

  defp get_decimal(_, _), do: nil

  defp recommendation_from_score(score) when score >= 75, do: "launch_immediately"
  defp recommendation_from_score(score) when score >= 60, do: "launch_later"
  defp recommendation_from_score(score) when score >= 45, do: "research_more"
  defp recommendation_from_score(_), do: "reject"

  defp default_exec_summary(product_name, completed_count) do
    "Product intelligence analysis completed for #{product_name} in Pakistan. " <>
      "Acquisition layer captured data from #{completed_count} research modules. " <>
      "Consumer interest and pricing indexes were analyzed for urban markets (Karachi, Lahore, Islamabad). " <>
      "We recommend evaluating supply costs and packaging quality for modern trade retail listing."
  end

  # Make sure live listings are saved back to the snapshot or worker results data structure
  defp save_listings_to_run(run_id, results_map) do
    # Ecommerce market_listings — persist to normalized_market_listings table
    ecommerce_listings =
      get_in(results_map, ["ecommerce_search", "market_listings"]) ||
        get_in(results_map, ["ecommerce_search", :market_listings]) ||
        get_in(results_map, ["google_shopping", "market_listings"]) ||
        get_in(results_map, ["google_shopping", :market_listings]) || []

    product_name =
      get_in(results_map, ["ecommerce_search", "product_name"]) ||
        get_in(results_map, ["identify_product", "product_name"]) || "unknown"

    Enum.each(ecommerce_listings, fn listing ->
      url = listing["url"] || listing[:url]
      title = listing["title"] || listing[:title]

      if url && url != "" && title && title != "" do
        try do
          normalized_listing = %{
            "title" => title,
            "url" => url,
            "platform" => listing["platform"] || listing[:platform],
            "price_pkr" => listing["price_pkr"] || listing[:price_pkr],
            "price_text" => listing["price_text"] || listing[:price_text],
            "brand" => listing["brand"] || listing[:brand],
            "rating" => listing["rating"] || listing[:rating],
            "reviews" => listing["reviews"] || listing[:reviews]
          }

          Pip.MarketResearch.Normalize.normalize_and_insert(
            normalized_listing,
            product_name,
            []
          )
        rescue
          e ->
            Logger.warning(
              "FinalIntelligenceWorker: failed to persist listing #{inspect(url)}: #{Exception.message(e)}"
            )
        end
      end
    end)

    # Suppliers — always persist if available, not gated behind ecommerce listings
    suppliers =
      get_in(results_map, ["supplier_discovery", "notable_suppliers"]) ||
        get_in(results_map, ["supplier_discovery", :notable_suppliers]) || []

    Enum.each(suppliers, fn supplier ->
      company_name = supplier["company"] || supplier[:company]

      if company_name && company_name != "" do
        %Pip.Analysis.SupplierResult{}
        |> Pip.Analysis.SupplierResult.changeset(%{
          run_id: run_id,
          company_name: company_name,
          company_type: supplier["type"] || supplier[:type] || "Wholesaler",
          location: supplier["location"] || supplier[:location] || "Pakistan",
          source_url: supplier["source_url"] || supplier[:source_url] || "",
          signals: supplier
        })
        |> Repo.insert(on_conflict: :nothing)
      end
    end)

    # Competitors — always persist if available
    competitors =
      get_in(results_map, ["competitor_analysis", "market_leaders"]) ||
        get_in(results_map, ["competitor_analysis", :market_leaders]) || []

    Enum.each(competitors, fn competitor ->
      competitor_name = competitor["name"] || competitor[:name]

      if competitor_name && competitor_name != "" do
        %Pip.Analysis.CompetitorResult{}
        |> Pip.Analysis.CompetitorResult.changeset(%{
          run_id: run_id,
          competitor_name: competitor_name,
          positioning: competitor["positioning"] || competitor[:positioning] || "standard",
          market_share: competitor["market_share"] || competitor[:market_share] || "0%",
          signals: competitor
        })
        |> Repo.insert(on_conflict: :nothing)
      end
    end)
  end
end
