defmodule Pip.Analysis.Workers.RiskAnalysisWorker do
  @moduledoc "Module 16 — Risk Analysis for Pakistani market"
  require Logger
  alias Pip.Analysis.AIClient

  def run(product_name, _run_id) do
    Logger.info("RiskAnalysisWorker: risks for #{product_name}")

    prompt = """
    Comprehensively assess business risks for selling "#{product_name}" in Pakistan in 2025.
    Consider Pakistan-specific risks: PKR devaluation, import restrictions, SBP policies,
    political instability, flood/climate impact on supply chains, electricity costs, inflation.

    Return ONLY valid JSON (no markdown):
    {
      "overall_risk_level": "medium",
      "risk_score": 38,
      "supply_risk": "medium",
      "supply_risk_detail": "Import-dependent; PKR devaluation increases costs. Seasonal supply gaps possible.",
      "storage_risk": "medium",
      "storage_risk_detail": "Pakistan's hot climate requires proper storage. Power outages risk for refrigerated items.",
      "competition_risk": "moderate",
      "competition_risk_detail": "Growing market with established players. Price competition from unbranded loose product.",
      "demand_risk": "low",
      "demand_risk_detail": "Health trend is structural and growing. Demand resilient even during economic downturns.",
      "expiry_risk": "low",
      "expiry_risk_detail": "Long shelf life if stored correctly. Minimal waste risk.",
      "currency_risk": "high",
      "currency_risk_detail": "PKR depreciation of 15-20% annually increases import costs significantly.",
      "regulatory_risk": "low",
      "regulatory_risk_detail": "Standard PSQCA food import requirements. Halal certification straightforward.",
      "inflation_risk": "high",
      "inflation_risk_detail": "Pakistan CPI running at 20-25%; consumer purchasing power squeeze.",
      "electricity_cost_risk": "medium",
      "political_risk": "medium",
      "political_risk_detail": "Political instability can affect import policies and LC opening.",
      "seasonal_risk": "low",
      "flood_climate_risk": "low",
      "key_risks": [
        "Currency: PKR devaluation increases import costs 15-25% annually",
        "Inflation: Consumer purchasing power reduction limits premium pricing",
        "Supply: Import disruptions during LC restrictions or policy changes"
      ],
      "risk_mitigation_strategies": [
        "Maintain 60-90 day inventory to hedge currency fluctuations",
        "Source from 2-3 suppliers to reduce single-source dependency",
        "Price in smaller pack sizes to maintain affordability during inflation",
        "Build local supplier relationships as backup"
      ],
      "overall_risk_summary": "2-3 sentence overall risk assessment specific to Pakistan",
      "data_quality": "live",
      "data_confidence": 88
    }
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, data}

      {:error, _} ->
        {:ok,
         %{
           "overall_risk_level" => "medium",
           "risk_score" => 40,
           "supply_risk" => "medium",
           "currency_risk" => "high",
           "overall_risk_summary" => "Standard Pakistan market risks apply for #{product_name}.",
           "data_quality" => "minimal",
           "data_confidence" => 50,
           "synthesis_mode" => "fallback"
         }}
    end
  end
end
