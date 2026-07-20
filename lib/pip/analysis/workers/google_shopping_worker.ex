defmodule Pip.Analysis.Workers.GoogleShoppingWorker do
  @moduledoc """
  Module 03 — Google Shopping Analysis

  Searches Google Shopping for Pakistani product listings with real prices,
  brands, and availability. Uses Serper shopping API + DuckDuckGo fallback.
  """
  require Logger
  alias Pip.MarketResearch.{Search, Search.Serper}
  alias Pip.MarketResearch.{FallbackAnalyzer, Synthesizer, PriceAnalyzer}

  def run(product_name, _run_id) do
    Logger.info("GoogleShoppingWorker: searching shopping for #{product_name}")

    # Try Serper Shopping first
    shopping_results =
      case Serper.search("#{product_name} Pakistan", type: :shopping, num: 20) do
        {:ok, data} -> data
        _ -> %{result_count: 0, results: []}
      end

    # Also search general buy queries
    web_evidence =
      Search.multi_search([
        "buy #{product_name} Pakistan price",
        "#{product_name} online price PKR Pakistan"
      ])

    # Extract and analyze prices
    all_results = (shopping_results[:results] || []) ++ (web_evidence[:results] || [])

    price_stats =
      PriceAnalyzer.analyze(
        Enum.map(all_results, fn r ->
          %{price_pkr: PriceAnalyzer.parse_price(r[:price_text] || r[:snippet] || "")}
        end)
      )

    evidence = %{
      shopping_results: shopping_results,
      web_evidence: web_evidence,
      price_stats: price_stats,
      result_count: length(all_results)
    }

    if length(all_results) == 0 do
      {:ok, FallbackAnalyzer.ecommerce(product_name, evidence)}
    else
      schema_prompt = """
      Analyze Google Shopping results for "#{product_name}" in Pakistan. Return ONLY valid JSON:
      {
        "listings_found": 12,
        "price_range_pkr": "Rs. 750 – Rs. 1,400",
        "lowest_price_pkr": 750,
        "highest_price_pkr": 1400,
        "average_price_pkr": 980,
        "top_brands_found": ["brand1", "brand2", "brand3"],
        "common_package_sizes": ["250g", "500g", "1kg"],
        "shipping_available": true,
        "cod_available": true,
        "price_trend": "stable|increasing|decreasing",
        "best_value_option": "Brief description of best deal found",
        "confidence_score": 85,
        "data_quality": "live|partial|limited",
        "key_findings": "2-3 sentences based on actual shopping results"
      }
      """

      Synthesizer.synthesize(product_name, "Google Shopping", evidence, schema_prompt)
    end
  end
end
