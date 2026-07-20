defmodule Pip.MarketIntelligence.IntelligenceScore do
  @moduledoc """
  Calculates a normalized product intelligence score from parsed research signals.

  The score aggregates demand, competition, supplier strength, availability,
  growth, trend, profitability, packaging, storage, and risk into a single
  launch-readiness index.
  """

  @type score_inputs :: %{
          demand_score: number() | nil,
          competition_score: number() | nil,
          supplier_score: number() | nil,
          availability_score: number() | nil,
          growth_score: number() | nil,
          trend_score: number() | nil,
          profitability_score: number() | nil,
          risk_score: number() | nil,
          packaging_score: number() | nil,
          storage_score: number() | nil,
          marketing_score: number() | nil
        }

  @spec calculate(score_inputs()) :: map()
  def calculate(inputs) do
    demand = normalize(inputs[:demand_score] || inputs["demand_score"])
    competition = normalize(inputs[:competition_score] || inputs["competition_score"])
    supplier = normalize(inputs[:supplier_score] || inputs["supplier_score"])
    availability = normalize(inputs[:availability_score] || inputs["availability_score"])
    growth = normalize(inputs[:growth_score] || inputs["growth_score"])
    trend = normalize(inputs[:trend_score] || inputs["trend_score"])
    profitability = normalize(inputs[:profitability_score] || inputs["profitability_score"])
    risk = normalize(inputs[:risk_score] || inputs["risk_score"])
    packaging = normalize(inputs[:packaging_score] || inputs["packaging_score"])
    storage = normalize(inputs[:storage_score] || inputs["storage_score"])
    marketing = normalize(inputs[:marketing_score] || inputs["marketing_score"])

    risk_adjusted = 100 - risk

    weighted_score =
      [
        {demand, 0.16},
        {competition, 0.1},
        {supplier, 0.12},
        {availability, 0.1},
        {growth, 0.1},
        {trend, 0.1},
        {profitability, 0.12},
        {risk_adjusted, 0.08},
        {packaging, 0.06},
        {storage, 0.06},
        {marketing, 0.1}
      ]
      |> Enum.reduce({0, 0}, fn {value, weight}, {total, total_weight} ->
        {total + value * weight, total_weight + weight}
      end)
      |> then(fn {total, total_weight} -> round(total / total_weight) end)

    recommendation = score_to_recommendation(weighted_score)

    %{
      overall_score: clamp(weighted_score, 0, 100),
      demand_score: demand,
      competition_score: competition,
      supplier_score: supplier,
      availability_score: availability,
      growth_score: growth,
      trend_score: trend,
      profitability_score: profitability,
      risk_score: risk,
      packaging_score: packaging,
      storage_score: storage,
      marketing_score: marketing,
      recommendation: recommendation
    }
  end

  defp normalize(nil), do: 50
  defp normalize(value) when is_integer(value), do: clamp(value, 0, 100)
  defp normalize(value) when is_float(value), do: clamp(round(value), 0, 100)
  defp normalize(value) when is_binary(value), do: parse_score(value)

  defp parse_score(value) do
    case Integer.parse(value) do
      {num, _} -> clamp(num, 0, 100)
      :error -> 50
    end
  end

  defp clamp(value, min, _max) when value < min, do: min
  defp clamp(value, _, max) when value > max, do: max
  defp clamp(value, _, _), do: value

  defp score_to_recommendation(score) when score >= 78, do: "launch_immediately"
  defp score_to_recommendation(score) when score >= 58, do: "launch_later"
  defp score_to_recommendation(score) when score >= 45, do: "research_more"
  defp score_to_recommendation(_), do: "reject"
end
