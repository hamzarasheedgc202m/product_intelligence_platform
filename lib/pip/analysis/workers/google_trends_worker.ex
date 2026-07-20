defmodule Pip.Analysis.Workers.GoogleTrendsWorker do
  @moduledoc "Module 11 — Google Trends (AI-knowledge fallback when search unavailable)"
  require Logger
  alias Pip.MarketResearch
  alias Pip.MarketResearch.Synthesizer

  def run(product_name, _run_id) do
    Logger.info("GoogleTrendsWorker: trends for #{product_name}")
    evidence = MarketResearch.search_trends(product_name)

    schema_prompt = """
    Return ONLY valid JSON for Google Trends analysis of "#{product_name}" in Pakistan:
    {
      "trend_direction": "increasing",
      "trend_score": 72,
      "trend_momentum": "steady",
      "yoy_growth_percent": 15,
      "peak_months": ["October", "November", "December", "January"],
      "low_months": ["June", "July"],
      "seasonality": "moderate",
      "seasonality_pattern": "Describe specific seasonal demand pattern for this product",
      "search_volume_estimate": "medium",
      "related_searches": ["#{product_name} Pakistan", "buy #{product_name} online", "#{product_name} price PKR"],
      "geographic_hotspots_pakistan": ["Karachi", "Lahore", "Islamabad"],
      "social_media_trend": "growing",
      "youtube_content_available": true,
      "tiktok_viral_potential": "medium",
      "ramadan_demand_boost": true,
      "5_year_outlook": "moderate_growth",
      "health_trend_connection": "Explain how health trends in Pakistan affect this product",
      "key_findings": "2-3 specific sentences about search trend signals for this product in Pakistan",
      "data_quality": "estimated",
      "data_confidence": 68
    }
    """

    Synthesizer.synthesize(product_name, "Google Trends", evidence, schema_prompt)
  end
end
