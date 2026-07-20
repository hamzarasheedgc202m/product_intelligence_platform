defmodule Pip.Analysis.Workers.SWOTGenerationWorker do
  @moduledoc """
  Module 18 — SWOT Generation

  Generates a dedicated SWOT analysis using AI synthesis of all
  previous worker results. Runs after most data workers complete.
  Falls back to evidence-based SWOT if AI unavailable.
  """
  require Logger
  import Ecto.Query
  alias Pip.{Repo}
  alias Pip.Analysis.{WorkerResult, AIClient}

  # Workers whose data feeds into SWOT
  @data_workers ~w(identify_product ecommerce_search market_demand
                   competitor_analysis supplier_discovery pricing_analysis
                   risk_analysis profitability_estimation google_trends)

  def run(product_name, run_id) do
    Logger.info("SWOTGenerationWorker: generating SWOT for #{product_name}")

    # Collect completed data worker results
    worker_data =
      from(wr in WorkerResult,
        where: wr.run_id == ^run_id,
        where: wr.worker_key in ^@data_workers,
        where: wr.status in ["completed", "partial"]
      )
      |> Repo.all()
      |> Map.new(fn wr -> {wr.worker_key, wr.result_data} end)

    ecommerce = worker_data["ecommerce_search"] || %{}
    demand = worker_data["market_demand"] || %{}
    competitor = worker_data["competitor_analysis"] || %{}
    risk = worker_data["risk_analysis"] || %{}
    _pricing = worker_data["pricing_analysis"] || %{}
    profit = worker_data["profitability_estimation"] || %{}
    trends = worker_data["google_trends"] || %{}
    supplier = worker_data["supplier_discovery"] || %{}

    context_str = Jason.encode!(worker_data, pretty: false) |> String.slice(0, 6000)

    prompt = """
    You are a senior Pakistani market analyst. Based on the following research data for
    "#{product_name}" in Pakistan, generate a comprehensive SWOT analysis.

    Research Data Summary:
    #{context_str}

    Return ONLY valid JSON:
    {
      "strengths": [
        "Strength 1: specific detail based on data",
        "Strength 2: specific detail based on data",
        "Strength 3: specific detail based on data",
        "Strength 4: specific detail based on data"
      ],
      "weaknesses": [
        "Weakness 1: specific detail based on data",
        "Weakness 2: specific detail based on data",
        "Weakness 3: specific detail based on data"
      ],
      "opportunities": [
        "Opportunity 1: specific detail based on Pakistan market",
        "Opportunity 2: specific detail based on trends",
        "Opportunity 3: specific detail based on gaps",
        "Opportunity 4: specific detail based on demand"
      ],
      "threats": [
        "Threat 1: specific detail based on risks",
        "Threat 2: specific detail based on competition",
        "Threat 3: specific detail based on market conditions"
      ],
      "overall_position": "strong|moderate|weak|uncertain",
      "swot_summary": "2-3 sentence SWOT summary for Pakistan market",
      "confidence_score": 82,
      "data_quality": "live|partial|limited"
    }
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, data}

      {:error, reason} ->
        Logger.warning("SWOT AI failed: #{inspect(reason)} — building evidence SWOT")

        {:ok,
         build_fallback_swot(
           product_name,
           ecommerce,
           demand,
           competitor,
           risk,
           profit,
           trends,
           supplier
         )}
    end
  end

  defp build_fallback_swot(
         product_name,
         ecommerce,
         demand,
         competitor,
         risk,
         profit,
         trends,
         supplier
       ) do
    availability = ecommerce["availability_score"] || 50
    demand_score = demand["demand_score"] || 50
    competition = competitor["competition_intensity"] || "moderate"
    risk_level = risk["overall_risk_level"] || "medium"
    margin = profit["estimated_gross_margin_percent"] || 25
    trend_dir = trends["trend_direction"] || "stable"
    supply_avail = supplier["supplier_availability"] || "good"

    %{
      "strengths" => [
        "Market availability score of #{availability}/100 on Pakistani e-commerce platforms",
        "Demand score #{demand_score}/100 — #{demand["demand_level"] || "moderate"} consumer interest",
        "Supplier #{supply_avail} in Pakistan with established wholesale channels",
        if(margin > 25,
          do: "Estimated gross margin of #{margin}% indicates viable profitability",
          else: "Established price points recognized by Pakistani consumers"
        )
      ],
      "weaknesses" => [
        "#{String.capitalize(competition)} competition from existing market players",
        "Requires proper storage and handling infrastructure in Pakistani climate",
        if(risk_level in ["high", "very_high"],
          do: "#{String.capitalize(risk_level)} overall risk profile requires careful management",
          else: "Price sensitivity among Pakistani consumers may limit premium positioning"
        )
      ],
      "opportunities" => [
        "#{String.capitalize(trend_dir)} search trend for #{product_name} in Pakistan",
        "Growing health consciousness driving demand in urban Pakistani markets",
        "Digital e-commerce channels (Daraz, etc.) offer low-cost market entry",
        "Organic and premium product segment remains underpenetrated in Pakistan"
      ],
      "threats" => [
        "PKR devaluation increases import costs for #{product_name}",
        "Established competitors with existing distribution networks",
        "Price volatility due to seasonal demand fluctuations in Pakistan"
      ],
      "overall_position" => if(demand_score >= 70, do: "moderate", else: "uncertain"),
      "swot_summary" =>
        "#{product_name} presents a #{if(demand_score >= 70, do: "promising", else: "moderate")} opportunity in Pakistan with #{competition} competition. Key strengths include growing demand trends and supplier availability. Main risks involve competitive pricing pressure and import cost fluctuations.",
      "confidence_score" => 45,
      "data_quality" => "partial",
      "synthesis_mode" => "evidence_based"
    }
  end
end
