defmodule Pip.MarketResearch.SearchTest do
  use ExUnit.Case, async: true

  alias Pip.MarketResearch.Search

  test "build_query_variants preserves prefix context for singular and plural words" do
    variants = Search.build_query_variants("Pumpkin Seeds")
    assert "pumpkin seeds pakistan" in variants
    assert "pumpkin seeds price pakistan" in variants
    assert "pumpkin seeds supplier pakistan" in variants
    refute "seeds pakistan" in variants
    refute "seeds price pakistan" in variants

    variants_singular = Search.build_query_variants("Pumpkin Seed")
    assert "pumpkin seed pakistan" in variants_singular
    assert "pumpkin seeds pakistan" in variants_singular
    assert "pumpkin seeds price pakistan" in variants_singular
    refute "seeds pakistan" in variants_singular
  end

  test "search_with_fallback returns a map with results or empty results" do
    # search_with_fallback should never crash — it returns results from whatever source is available
    {:ok, result} = Search.search_with_fallback("Pumpkin Seeds")
    assert is_map(result)
    assert Map.has_key?(result, :result_count)
    assert Map.has_key?(result, :results)
  end
end
