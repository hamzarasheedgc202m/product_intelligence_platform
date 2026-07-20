defmodule Pip.MarketResearch.PriceAnalyzerTest do
  use ExUnit.Case, async: true

  alias Pip.MarketResearch.PriceAnalyzer

  test "parse_price extracts PKR amounts" do
    assert %Decimal{} = PriceAnalyzer.parse_price("Rs. 1,150 per kg")
    assert %Decimal{} = PriceAnalyzer.parse_price("PKR 850")
  end

  test "analyze computes stats from listings" do
    listings = [
      %{price_pkr: Decimal.new("800")},
      %{price_pkr: Decimal.new("1000")},
      %{price_pkr: Decimal.new("1200")}
    ]

    stats = PriceAnalyzer.analyze(listings)
    assert stats.count == 3
    assert Decimal.equal?(stats.lowest, Decimal.new("800"))
    assert Decimal.equal?(stats.highest, Decimal.new("1200"))
  end
end
