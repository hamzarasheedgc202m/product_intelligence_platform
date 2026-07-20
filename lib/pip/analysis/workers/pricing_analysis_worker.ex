defmodule Pip.Analysis.Workers.PricingAnalysisWorker do
  @moduledoc "Module 10 — Pricing Intelligence. Uses AI when available, falls back to e-commerce search evidence."
  require Logger
  alias Pip.Analysis.AIClient
  alias Pip.MarketResearch

  def run(product_name, _run_id) do
    Logger.info("PricingAnalysisWorker: pricing for #{product_name}")

    case AIClient.ask_json(build_prompt(product_name)) do
      {:ok, data} ->
        {:ok, data}

      {:error, _} ->
        Logger.info("PricingAnalysisWorker: AI unavailable — using e-commerce search evidence")
        {:ok, build_from_evidence(product_name)}
    end
  end

  defp build_from_evidence(product_name) do
    evidence = MarketResearch.search_ecommerce(product_name)
    listings = Map.get(evidence, :listings, [])
    stats = Map.get(evidence, :price_stats, %{})
    count = length(listings)

    retail_low = stats[:lowest]
    retail_high = stats[:highest]
    retail_avg = stats[:average]

    wholesale_low =
      if retail_low && Decimal.gt?(retail_low, 0) do
        retail_low |> Decimal.mult(Decimal.new("0.6")) |> Decimal.round(0)
      end

    wholesale_high =
      if retail_high && Decimal.gt?(retail_high, 0) do
        retail_high |> Decimal.mult(Decimal.new("0.8")) |> Decimal.round(0)
      end

    %{
      "retail_price_low_pkr" => decimal_to_float(retail_low),
      "retail_price_high_pkr" => decimal_to_float(retail_high),
      "retail_price_avg_pkr" => decimal_to_float(retail_avg),
      "wholesale_price_low_pkr" => decimal_to_float(wholesale_low),
      "wholesale_price_high_pkr" => decimal_to_float(wholesale_high),
      "price_stability_score" => if(count >= 5, do: 65, else: 45),
      "price_stability" => if(count >= 5, do: "moderate", else: "low confidence"),
      "gst_percent" => 17,
      "key_findings" =>
        "Pricing derived from #{count} live e-commerce listings for #{product_name} in Pakistan." <>
          if(retail_low && retail_high,
            do: " Retail range: Rs. #{retail_low} – Rs. #{retail_high}.",
            else: ""
          ),
      "data_quality" => if(count >= 5, do: "partial", else: "limited"),
      "data_confidence" => if(count >= 5, do: 55, else: 30),
      "synthesis_mode" => "evidence_from_ecommerce"
    }
  end

  defp decimal_to_float(nil), do: nil
  defp decimal_to_float(%Decimal{} = d), do: d |> Decimal.round(2) |> Decimal.to_float()
  defp decimal_to_float(n) when is_number(n), do: n

  defp build_prompt(product_name) do
    """
    Provide comprehensive REALISTIC pricing data for "#{product_name}" in Pakistan as of 2025.
    Use your knowledge of actual Pakistani market prices (PKR), import costs, duties, and margins.

    Return ONLY valid JSON (no markdown):
    {
      "retail_price_low_pkr": 850,
      "retail_price_high_pkr": 2800,
      "retail_price_avg_pkr": 1650,
      "retail_price_median_pkr": 1500,
      "per_100g_price_pkr": 320,
      "per_kg_price_pkr": 3200,
      "price_stability_score": 65,
      "price_stability": "moderate",
      "price_trend": "increasing",
      "price_increase_percent_annual": 12,
      "supermarket_price_pkr": 1800,
      "online_price_pkr": 1500,
      "organic_store_price_pkr": 2400,
      "local_market_price_pkr": 1200,
      "wholesale_price_low_pkr": 700,
      "wholesale_price_high_pkr": 1100,
      "wholesale_price_avg_pkr": 900,
      "typical_markup_percent_retail": 55,
      "import_duty_percent": 25,
      "gst_percent": 17,
      "additional_surcharges_percent": 3,
      "seasonal_price_variation": "moderate",
      "price_elasticity": "moderate",
      "recommended_entry_price_pkr": 1450,
      "premium_price_ceiling_pkr": 2500,
      "budget_price_floor_pkr": 950,
      "price_per_unit_250g": 450,
      "price_per_unit_500g": 850,
      "price_per_unit_1kg": 1550,
      "sellers_price_summary": "Rs. 850 – Rs. 2,800 per 500g across Pakistani retail channels",
      "key_findings": "2-3 specific sentences about pricing for this product in Pakistan",
      "data_quality": "estimated",
      "data_confidence": 78
    }
    """
  end
end
