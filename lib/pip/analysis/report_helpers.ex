defmodule Pip.Analysis.ReportHelpers do
  @moduledoc """
  Shared formatting helpers for intelligence reports and LiveView templates.
  """

  @score_labels %{
    demand_score: "Market Demand",
    competition_score: "Competition",
    supplier_score: "Supplier Availability",
    availability_score: "Market Availability",
    price_stability_score: "Price Stability",
    storage_score: "Storage",
    packaging_score: "Packaging",
    marketing_score: "Marketing",
    risk_score: "Risk",
    growth_score: "Growth",
    trend_score: "Trend",
    brand_opportunity_score: "Brand Opportunity"
  }

  @recommendation_labels %{
    "launch_immediately" => "Strongly Recommended",
    "launch_later" => "Launch Later",
    "research_more" => "Research More",
    "reject" => "Not Recommended"
  }

  @recommendation_icons %{
    "launch_immediately" => "✅",
    "launch_later" => "🕐",
    "research_more" => "🔍",
    "reject" => "❌"
  }

  def score_labels, do: @score_labels

  def dashboard_scores(report) do
    [
      {:demand_score, report.demand_score},
      {:competition_score, report.competition_score},
      {:supplier_score, report.supplier_score},
      {:availability_score, report.availability_score},
      {:price_stability_score, report.price_stability_score},
      {:trend_score, report.trend_score},
      {:growth_score, report.growth_score},
      {:risk_score, report.risk_score}
    ]
  end

  def score_label(key) when is_atom(key), do: Map.get(@score_labels, key, humanize(key))

  def score_label(key) when is_binary(key) do
    try do
      score_label(String.to_existing_atom(key))
    rescue
      ArgumentError -> humanize(key)
    end
  end

  def score_level(score) when is_integer(score) and score >= 80, do: "Excellent"
  def score_level(score) when is_integer(score) and score >= 65, do: "High"
  def score_level(score) when is_integer(score) and score >= 50, do: "Moderate"
  def score_level(score) when is_integer(score) and score >= 35, do: "Low"
  def score_level(_), do: "—"

  def demand_level(score) when is_integer(score) and score >= 80, do: "High"
  def demand_level(score) when is_integer(score) and score >= 60, do: "Moderate"
  def demand_level(_), do: "Low"

  def competition_level(score) when is_integer(score) and score >= 75, do: "High"
  def competition_level(score) when is_integer(score) and score >= 50, do: "Moderate"
  def competition_level(_), do: "Low"

  def risk_display(score) when is_integer(score) and score <= 25, do: "Low"
  def risk_display(score) when is_integer(score) and score <= 50, do: "Medium"
  def risk_display(score) when is_integer(score) and score <= 75, do: "High"
  def risk_display(_), do: "—"

  def format_recommendation(nil), do: "Pending"
  def format_recommendation(rec), do: Map.get(@recommendation_labels, rec, rec)

  def recommendation_icon(nil), do: ""
  def recommendation_icon(rec), do: Map.get(@recommendation_icons, rec, "")

  def format_pkr(nil), do: "—"

  def format_pkr(%Decimal{} = d) do
    rounded = Decimal.round(d, 0)
    if Decimal.eq?(rounded, 0), do: "—", else: "Rs. #{Decimal.to_string(rounded)}"
  end

  def format_pkr(0), do: "—"
  def format_pkr(n) when is_number(n) and n <= 0, do: "—"
  def format_pkr(n) when is_number(n), do: "Rs. #{round(n)}"
  def format_pkr(n) when is_binary(n), do: "Rs. #{n}"

  def format_price_range(nil, nil), do: "—"

  def format_price_range(%Decimal{} = low, %Decimal{} = high) do
    if Decimal.eq?(low, 0) and Decimal.eq?(high, 0),
      do: "—",
      else: "#{format_pkr(low)} – #{format_pkr(high)}"
  end

  def format_price_range(low, high) do
    "#{format_pkr(low)} – #{format_pkr(high)}"
  end

  def format_percent(nil), do: "—"
  def format_percent(%Decimal{} = d), do: "#{Decimal.round(d, 0)}%"
  def format_percent(n) when is_number(n), do: "#{round(n)}%"
  def format_percent(n) when is_binary(n), do: "#{n}%"

  def trend_label("increasing"), do: "Increasing"
  def trend_label("stable"), do: "Stable"
  def trend_label("decreasing"), do: "Decreasing"
  def trend_label(other), do: other || "—"

  def worker_label("identify_product"), do: "Product Identification"
  def worker_label("internet_search"), do: "Google Search Analysis"
  def worker_label("google_shopping"), do: "Google Shopping Analysis"
  def worker_label("ecommerce_search"), do: "Pakistani Ecommerce Analysis"
  def worker_label("organic_stores"), do: "Organic Store Analysis"
  def worker_label("supplier_discovery"), do: "Supplier Discovery"
  def worker_label("manufacturer_discovery"), do: "Manufacturer Discovery"
  def worker_label("wholesale_market"), do: "Wholesale Market Analysis"
  def worker_label("pricing_analysis"), do: "Pricing Intelligence"
  def worker_label("google_trends"), do: "Google Trends"
  def worker_label("market_demand"), do: "Demand Intelligence"
  def worker_label("customer_analysis"), do: "Target Audience Analysis"
  def worker_label("storage_analysis"), do: "Storage Analysis"
  def worker_label("packaging_analysis"), do: "Packaging Analysis"
  def worker_label("competitor_analysis"), do: "Competitor Analysis"
  def worker_label("risk_analysis"), do: "Risk Analysis"
  def worker_label("profitability_estimation"), do: "Profitability Analysis"
  def worker_label("swot_generation"), do: "SWOT Generation"
  def worker_label("ai_recommendation"), do: "AI Recommendation"
  def worker_label("final_intelligence"), do: "Final Product Intelligence Engine"
  def worker_label(key), do: humanize(key)

  defp humanize(key) when is_atom(key) do
    key |> Atom.to_string() |> humanize()
  end

  defp humanize(key) when is_binary(key) do
    key
    |> String.replace("_", " ")
    |> String.split(" ")
    |> Enum.map(&String.capitalize/1)
    |> Enum.join(" ")
  end
end
