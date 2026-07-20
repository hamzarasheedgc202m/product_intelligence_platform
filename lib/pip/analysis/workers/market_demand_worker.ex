defmodule Pip.Analysis.Workers.MarketDemandWorker do
  @moduledoc "Module 12 — Demand Intelligence (AI-knowledge fallback when search unavailable)"
  require Logger
  alias Pip.MarketResearch
  alias Pip.MarketResearch.Synthesizer

  def run(product_name, _run_id) do
    Logger.info("MarketDemandWorker: demand for #{product_name}")
    evidence = MarketResearch.search_demand(product_name)

    schema_prompt = """
    Return ONLY valid JSON for market demand analysis of "#{product_name}" in Pakistan:
    {
      "demand_score": 74,
      "demand_level": "high",
      "popularity_score": 70,
      "search_frequency": "high",
      "competition_level": "moderate",
      "market_saturation": "moderate",
      "market_size_pkr_crore": "150-400 crore",
      "annual_growth_rate_percent": 12,
      "consumer_adoption_stage": "growth",
      "repeat_purchase_rate": "high",
      "need_type": "health_wellness",
      "need_category_explanation": "Specific explanation of why this product falls in this need category for Pakistani consumers",
      "market_applicability": "highly_applicable",
      "market_applicability_reason": "Specific reason why this product applies to Pakistani market",
      "urban_demand": "very_high",
      "rural_demand": "low",
      "demand_drivers": ["health consciousness", "fitness trend", "social media influence"],
      "demand_inhibitors": ["high price vs income", "low consumer awareness in rural areas"],
      "monthly_search_estimate": "25,000-75,000 searches/month",
      "purchase_frequency": "monthly",
      "gifting_potential": "moderate",
      "key_findings": "2-3 specific sentences about demand patterns for this product in Pakistan",
      "data_quality": "estimated",
      "data_confidence": 72
    }
    """

    Synthesizer.synthesize(product_name, "Market Demand", evidence, schema_prompt)
  end
end
