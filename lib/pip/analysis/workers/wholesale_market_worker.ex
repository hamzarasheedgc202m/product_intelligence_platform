defmodule Pip.Analysis.Workers.WholesaleMarketWorker do
  @moduledoc """
  Module 09 — Wholesale Market Analysis

  Researches Pakistan's major wholesale markets: Jodia Bazaar Karachi,
  Azam Cloth Market, Lahore wholesale markets, Peshawar commodity markets.
  Finds real wholesale prices and market dynamics.
  """
  require Logger
  alias Pip.MarketResearch.{Search, Synthesizer}

  def run(product_name, _run_id) do
    Logger.info("WholesaleMarketWorker: wholesale markets for #{product_name}")

    evidence =
      try do
        Search.multi_search([
          "#{product_name} wholesale price Jodia Bazaar Karachi",
          "#{product_name} wholesale market Lahore Pakistan",
          "#{product_name} mandi price Pakistan",
          "#{product_name} bulk price Pakistan distributor"
        ])
      rescue
        e ->
          Logger.warning("WholesaleMarketWorker: search crashed: #{Exception.message(e)}")
          %{result_count: 0, results: []}
      end

    schema_prompt = """
    Analyze wholesale market data for "#{product_name}" in Pakistan. Return ONLY valid JSON:
    {
      "wholesale_price_low_pkr": 550,
      "wholesale_price_high_pkr": 700,
      "wholesale_price_avg_pkr": 620,
      "bulk_price_per_kg_pkr": 600,
      "major_wholesale_markets": [
        {"market": "Jodia Bazaar", "city": "Karachi", "price_pkr": 580, "availability": "good"},
        {"market": "Lahore Wholesale", "city": "Lahore", "price_pkr": 640, "availability": "moderate"}
      ],
      "minimum_wholesale_order_kg": 25,
      "minimum_wholesale_order_pkr": 15000,
      "credit_terms_available": true,
      "typical_credit_days": 30,
      "seasonal_price_variation_percent": 15,
      "wholesale_margin_from_retail_percent": 35,
      "market_days": "all week",
      "payment_methods": ["cash", "bank_transfer", "cheque"],
      "packaging_at_wholesale": "loose|basic|branded",
      "price_negotiable": true,
      "confidence_score": 70,
      "data_quality": "live|partial|limited",
      "key_findings": "2-3 sentences about wholesale market conditions in Pakistan"
    }
    """

    {:ok, data} =
      Synthesizer.synthesize(product_name, "Wholesale Market", evidence, schema_prompt)

    {:ok, data}
  end
end
