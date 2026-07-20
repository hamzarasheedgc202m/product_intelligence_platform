defmodule Pip.MarketIntelligence.SearchOrchestratorTest do
  use ExUnit.Case, async: true

  alias Pip.MarketIntelligence.SearchOrchestrator
  alias Pip.MarketResearch.Search

  test "builds an extensive keyword plan for a product" do
    plan = SearchOrchestrator.build_search_plan("Pumpkin Seeds")

    assert length(plan.keywords) >= 50
    assert "pumpkin seeds" in plan.keywords
    assert "pumpkin seeds pakistan" in plan.keywords
    assert "pumpkin seeds wholesale pakistan" in plan.keywords
    assert "pumpkin seed supplier pakistan" in plan.keywords
    assert plan.research_depth == "very_deep"
    assert plan.search_goals.target_products >= 500
    assert plan.search_goals.no_hard_limit == true
  end

  test "builds a multi-source market research plan" do
    plan = SearchOrchestrator.build_search_plan("Chia Seeds")

    assert length(plan.sources) >= 20
    sources = Enum.map(plan.sources, & &1.source)
    assert "google_pakistan" in sources
    assert "google_shopping" in sources
    assert "bing_search" in sources
    assert "pakistani_manufacturer_websites" in sources
    assert "pakistani_importers" in sources
    assert "daraz" in sources
    assert "facebook_shops" in sources
    assert "google_maps_business_listings" in sources
    assert Enum.at(plan.sources, 0).source == "google_pakistan"
  end

  test "expands product queries with market and supplier variants" do
    queries = Search.build_query_variants("pumpkin seeds")

    assert length(queries) >= 8
    assert "pumpkin seeds pakistan" in queries
    assert "pumpkin seeds price pakistan" in queries
    assert "pumpkin seeds supplier pakistan" in queries
    assert "pumpkin seeds wholesale pakistan" in queries
    assert "pumpkin seeds buy online pakistan" in queries
  end
end
