defmodule Pip.Analysis.Workers.AIRecommendationWorker do
  @moduledoc """
  Module 19 — AI Recommendation

  Reads all preceding worker results (Modules 01–18), feeds them to GPT-4o-mini
  to generate executive summary, business opportunity, risk summary, marketing
  strategy, launch strategy, and pricing recommendations.
  """

  require Logger
  import Ecto.Query

  alias Pip.{Repo}
  alias Pip.Analysis.{WorkerResult, AIClient}

  def run(product_name, run_id) do
    Logger.info("AIRecommendationWorker: compiling narrative for #{product_name}")

    # Fetch all previous worker results
    worker_results =
      from(wr in WorkerResult,
        where:
          wr.run_id == ^run_id and
            wr.worker_key not in ["ai_recommendation", "final_intelligence"]
      )
      |> Repo.all()
      |> Map.new(fn wr -> {wr.worker_key, wr.result_data} end)

    context = build_context_summary(worker_results)

    prompt = """
    You are a senior Pakistani market research analyst and business intelligence expert.
    You have just completed a comprehensive research study on "#{product_name}" for the
    Pakistani market (2025). Below is the compiled research data from 18 specialized
    analysis modules (including SWOT, pricing, demand, competitor and supplier discovery):

    #{context}

    Based on this comprehensive research data, generate the STRATEGIC AI RECOMMENDATIONS.

    Return ONLY valid JSON with this EXACT structure (no markdown, no code fences):
    {
      "recommendation": "launch_immediately|launch_later|research_more|reject",
      "executive_summary": "Write a compelling 3-4 paragraph executive summary covering market opportunity, competitive landscape, target customer, and why this product is a good/bad opportunity in Pakistan right now.",
      "business_opportunity": "Write a detailed 2-3 paragraph business opportunity analysis. Include market size estimate, growth potential, ideal customer profile, and why now is the right time.",
      "risk_summary": "Write a detailed risk assessment paragraph covering the top 3-4 risks in Pakistan and how to mitigate them.",
      "marketing_strategy": "Write a concrete 3-4 paragraph marketing strategy for Pakistan including digital marketing, influencer strategy, retail placement, and seasonal campaigns.",
      "launch_strategy": "Write a step-by-step 90-day launch strategy for Pakistan with Week 1-4, Month 2, and Month 3 milestones.",
      "pricing_recommendation": "Write a detailed pricing strategy including recommended retail price, wholesale price, promotional pricing, and pricing rationale for Pakistani consumer segments."
    }
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, data}

      {:error, reason} ->
        Logger.warning(
          "AI recommendation prompt failed: #{inspect(reason)} — using fallback narratives"
        )

        {:ok, build_fallback_recommendation(product_name, worker_results)}
    end
  end

  defp build_fallback_recommendation(product_name, worker_results) do
    _identify = worker_results["identify_product"] || %{}
    ecommerce = worker_results["ecommerce_search"] || %{}
    _demand = worker_results["market_demand"] || %{}
    trends = worker_results["google_trends"] || %{}
    pricing = worker_results["pricing_analysis"] || %{}

    price_range =
      ecommerce["all_sellers_price_range"] || pricing["sellers_price_summary"] ||
        "competitively within observed PKR range"

    listings = ecommerce["number_of_sellers"] || 0
    platforms = ecommerce["platforms_available_count"] || 0

    %{
      "recommendation" => "launch_later",
      "executive_summary" =>
        "Analysis for #{product_name} shows steady market activity with #{listings} listings across #{platforms} Pakistani platforms. The demand trend is #{trends["trend_direction"] || "stable"}. We recommend careful listing and supplier sourcing.",
      "business_opportunity" =>
        "Growing consumer health trends in Pakistan drive interest in #{product_name}. E-commerce platforms like Daraz and modern supermarkets present a low-barrier channel to capture urban market segments.",
      "risk_summary" =>
        "Primary risks include high local inflation, PKR currency fluctuations affecting import supply costs, and price competition from loose/unbranded sellers.",
      "marketing_strategy" =>
        "Leverage social media influencer campaigns, digital ads, and target health-conscious urban shoppers. Utilize WhatsApp and Facebook group marketing to build direct consumer relationships.",
      "launch_strategy" =>
        "Phase 1 (Month 1): Secure supplier and pack samples. Phase 2 (Month 2): Build e-commerce catalog listings. Phase 3 (Month 3): Scale distribution in major tier-1 supermarkets.",
      "pricing_recommendation" =>
        "Pricing should align with the observed market range: #{price_range}. Focus on smaller 250g/500g pouches to keep price points affordable."
    }
  end

  # Build a concise context summary from worker results for the final prompt
  defp build_context_summary(worker_results) do
    worker_results
    |> Enum.map(fn {key, data} ->
      data_str = Jason.encode!(data) |> String.slice(0, 1500)
      "## #{format_worker_key(key)}\n#{data_str}"
    end)
    |> Enum.join("\n\n")
    |> String.slice(0, 18_000)
  end

  defp format_worker_key(key) do
    key
    |> String.replace("_", " ")
    |> String.split(" ")
    |> Enum.map(&String.capitalize/1)
    |> Enum.join(" ")
  end
end
