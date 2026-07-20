defmodule Pip.Analysis.Workers.OrganicStoresWorker do
  @moduledoc "Module 05 — Organic Store Analysis (AI-knowledge fallback when search unavailable)"
  require Logger
  alias Pip.MarketResearch
  alias Pip.MarketResearch.Synthesizer

  def run(product_name, _run_id) do
    Logger.info("OrganicStoresWorker: organic stores for #{product_name}")

    evidence =
      try do
        MarketResearch.search_organic(product_name)
      rescue
        e ->
          Logger.warning("OrganicStoresWorker: search crashed: #{Exception.message(e)}")
          %{}
      end

    schema_prompt = """
    Return ONLY valid JSON for organic/health store analysis of "#{product_name}" in Pakistan:
    {
      "organic_market_presence": "moderate",
      "health_store_availability": "available",
      "organic_retail_price_low_pkr": 950,
      "organic_retail_price_high_pkr": 1800,
      "organic_retail_price_avg_pkr": 1350,
      "organic_premium_percent": 30,
      "common_organic_brands": ["BioOrganic", "Organic Pakistan", "Nature's Best"],
      "local_organic_brands": ["Organic Pakistan", "PurePak Organics"],
      "imported_organic_brands": ["Organic India", "Nutiva"],
      "typical_packaging_type": "resealable_bag",
      "health_claims_used": ["100% Natural", "Cold Pressed", "No Additives"],
      "organic_market_growth": "growing",
      "online_organic_channels_available": true,
      "major_health_stores": ["The Organic Shop Karachi", "Healthy Planet Lahore", "Nature's Pantry Islamabad"],
      "organic_availability_score": 65,
      "premium_positioning_possible": true,
      "key_findings": "2-3 specific sentences about organic market presence for this product in Pakistan",
      "data_quality": "estimated",
      "data_confidence": 68
    }
    """

    {:ok, data} =
      Synthesizer.synthesize(product_name, "Organic Store Analysis", evidence, schema_prompt)

    {:ok, data}
  end
end
