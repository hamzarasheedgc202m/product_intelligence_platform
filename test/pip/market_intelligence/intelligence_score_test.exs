defmodule Pip.MarketIntelligence.IntelligenceScoreTest do
  use ExUnit.Case, async: true

  alias Pip.MarketIntelligence.IntelligenceScore

  test "aggregates weighted scores into actionable recommendation" do
    score =
      IntelligenceScore.calculate(%{
        demand_score: 85,
        competition_score: 70,
        supplier_score: 90,
        availability_score: 80,
        growth_score: 75,
        trend_score: 78,
        profitability_score: 82,
        risk_score: 20,
        packaging_score: 72,
        storage_score: 68,
        marketing_score: 76
      })

    assert score.overall_score >= 75
    assert score.recommendation == "launch_immediately"
  end

  test "defaults missing inputs to a balanced score" do
    score = IntelligenceScore.calculate(%{})

    assert score.overall_score == 50
    assert score.recommendation == "research_more"
  end
end
