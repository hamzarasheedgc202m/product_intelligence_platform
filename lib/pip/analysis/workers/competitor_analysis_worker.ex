defmodule Pip.Analysis.Workers.CompetitorAnalysisWorker do
  @moduledoc "Module 06 — Competitor Analysis (AI-knowledge fallback when search unavailable)"
  require Logger
  alias Pip.MarketResearch
  alias Pip.MarketResearch.Synthesizer

  def run(product_name, _run_id) do
    Logger.info("CompetitorAnalysisWorker: competitors for #{product_name}")

    evidence =
      try do
        MarketResearch.search_competitors(product_name)
      rescue
        e ->
          Logger.warning("CompetitorAnalysisWorker: search crashed: #{Exception.message(e)}")
          %{}
      end

    schema_prompt = """
    Return ONLY valid JSON for competitor analysis of "#{product_name}" in Pakistan:
    {
      "total_competitors_estimate": 25,
      "competition_intensity": "moderate",
      "competition_score": 62,
      "market_leader_dominance": "fragmented",
      "new_entrant_difficulty": "medium",
      "brand_opportunity": "moderate",
      "white_label_opportunity": true,
      "private_label_potential": true,
      "market_leaders": [
        {"name": "Leading Brand A", "market_share_estimate": "25%", "positioning": "premium", "origin": "imported", "price_pkr": 1800},
        {"name": "Local Brand B", "market_share_estimate": "15%", "positioning": "value", "origin": "local", "price_pkr": 950},
        {"name": "Imported Brand C", "market_share_estimate": "12%", "positioning": "organic", "origin": "imported", "price_pkr": 2200}
      ],
      "premium_brands": ["Imported Premium A", "Organic Brand B"],
      "mid_range_brands": ["Mid Brand A", "Mid Brand B"],
      "budget_brands": ["Budget Brand A"],
      "local_pakistani_brands": ["Local Brand B", "Pak Foods"],
      "imported_brands": ["Imported Brand A", "Imported Brand C"],
      "unbranded_loose_available": true,
      "dominant_origin": "imported",
      "gap_in_market": "Specific gap description for this product in Pakistan",
      "price_war_risk": "low",
      "differentiation_opportunities": ["organic positioning", "premium packaging", "local sourcing"],
      "key_findings": "2-3 specific sentences about competitive landscape for this product in Pakistan",
      "data_quality": "estimated",
      "data_confidence": 72
    }
    """

    {:ok, data} =
      Synthesizer.synthesize(product_name, "Competitor Analysis", evidence, schema_prompt)

    {:ok, data}
  end
end
