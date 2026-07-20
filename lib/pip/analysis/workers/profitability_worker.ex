defmodule Pip.Analysis.Workers.ProfitabilityWorker do
  @moduledoc "Module 17 — Profitability Analysis for Pakistani market"
  require Logger
  alias Pip.Analysis.AIClient

  def run(product_name, _run_id) do
    Logger.info("ProfitabilityWorker: profitability for #{product_name}")

    prompt = """
    Calculate detailed realistic profitability for selling "#{product_name}" in Pakistan in 2025.
    Consider: wholesale cost + import duty (25%) + GST (17%) + logistics + storage + marketing + profit margin.

    Return ONLY valid JSON (no markdown):
    {
      "estimated_purchase_price_pkr": 850,
      "landed_cost_pkr": 1100,
      "import_duty_cost_pkr": 212,
      "gst_cost_pkr": 187,
      "logistics_cost_pkr": 80,
      "packaging_cost_pkr": 35,
      "estimated_selling_price_pkr": 1650,
      "estimated_gross_margin_percent": 33,
      "estimated_net_margin_percent": 18,
      "estimated_roi_percent": 48,
      "break_even_units_monthly": 180,
      "payback_period_months": 3,
      "monthly_revenue_potential_pkr": 247500,
      "monthly_profit_potential_pkr": 44550,
      "annual_profit_potential_pkr": 534600,
      "overhead_estimate": "medium",
      "logistics_cost_percent": 8,
      "storage_cost_percent": 3,
      "marketing_cost_percent": 8,
      "packaging_cost_percent": 4,
      "gst_rate_percent": 17,
      "import_duty_percent": 25,
      "working_capital_needed_pkr": 650000,
      "initial_investment_pkr": 950000,
      "profitability_rating": "good",
      "investment_worthiness": "recommended",
      "cash_flow_cycle_days": 45,
      "scalability": "high",
      "daraz_commission_percent": 8,
      "distributor_margin_percent": 12,
      "retailer_margin_percent": 22,
      "cost_breakdown": {
        "product_cost": 52,
        "import_duty": 13,
        "gst": 11,
        "logistics": 5,
        "packaging": 2,
        "marketing": 8,
        "overhead": 5,
        "profit": 18
      },
      "key_findings": "2-3 specific sentences about profitability for this product in Pakistan",
      "data_quality": "estimated",
      "data_confidence": 75
    }
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, data}

      {:error, _} ->
        {:ok,
         %{
           "estimated_gross_margin_percent" => 25,
           "estimated_net_margin_percent" => 12,
           "estimated_roi_percent" => 30,
           "profitability_rating" => "moderate",
           "gst_rate_percent" => 17,
           "key_findings" => "Profitability analysis for #{product_name} in Pakistan.",
           "data_quality" => "minimal",
           "data_confidence" => 40,
           "synthesis_mode" => "fallback"
         }}
    end
  end
end
