defmodule Pip.DecisionEngine.Scoring.ScoreCalculator do
  @moduledoc """
  Pure functional score calculation engine.

  Takes a fully-loaded ProductProfile and a ScoreWeightConfig,
  returns a map of dimension scores and a final weighted total.

  ## Design Decisions
  - Pure function — no side effects, no DB calls
  - Fully testable without mocks
  - Each dimension is calculated by its own private function
  - Scores are 0–100 per dimension; final score is weighted sum
  - Business Rule: Scores are SYSTEM CALCULATED — no manual override

  ## 11 Scoring Dimensions
  | # | Dimension             | Default Weight |
  |---|----------------------|----------------|
  | 1 | Market Potential      | 15%            |
  | 2 | Financial Viability   | 15%            |
  | 3 | Supplier Reliability  | 12%            |
  | 4 | Regulatory Compliance | 12%            |
  | 5 | Profit Margin         | 12%            |
  | 6 | Demand Confidence     | 10%            |
  | 7 | Storage Feasibility   | 8%             |
  | 8 | Brand Fit             | 8%             |
  | 9 | Risk Level            | 5%             |
  | 10| Time to Market        | 2%             |
  | 11| Sustainability        | 1%             |
  """

  alias Pip.ProductResearch.ProductProfile
  alias Pip.Analysis.IntelligenceReport

  @doc """
  Calculates scores from an AI IntelligenceReport (automated analysis path).
  Maps 13 AI scores to 11 decision dimensions.
  """
  def calculate_from_report(%IntelligenceReport{} = report, weights \\ %{}) do
    dimensions = %{
      market_potential: avg([report.demand_score, report.growth_score, report.trend_score]),
      financial_viability: avg([report.overall_score, safe_int(report.estimated_roi)]),
      supplier_reliability: report.supplier_score || 0,
      regulatory_compliance: 80,
      profit_margin: margin_score(report.estimated_gross_margin),
      demand_confidence: report.demand_score || 0,
      storage_feasibility: report.storage_score || 0,
      brand_fit: report.brand_opportunity_score || report.marketing_score || 0,
      risk_level: invert_risk(report.risk_score),
      time_to_market: report.availability_score || 0,
      sustainability: report.packaging_score || 0
    }

    final_score = calculate_weighted_total(dimensions, weights)

    Map.merge(dimensions, %{
      final_score: final_score,
      recommendation: derive_recommendation(final_score),
      scored_at: DateTime.utc_now(),
      source: :ai_analysis
    })
  end

  @doc """
  Calculates scores for all 11 dimensions from manual profile.
  Returns a map ready to insert into ProductScore.
  """
  def calculate(%ProductProfile{} = profile, weights \\ %{}) do
    dimensions = %{
      market_potential: score_market_potential(profile),
      financial_viability: score_financial_viability(profile),
      supplier_reliability: score_supplier_reliability(profile),
      regulatory_compliance: score_regulatory_compliance(profile),
      profit_margin: score_profit_margin(profile),
      demand_confidence: score_demand_confidence(profile),
      storage_feasibility: score_storage_feasibility(profile),
      brand_fit: score_brand_fit(profile),
      risk_level: score_risk_level(profile),
      time_to_market: score_time_to_market(profile),
      sustainability: score_sustainability(profile)
    }

    final_score = calculate_weighted_total(dimensions, weights)

    Map.merge(dimensions, %{
      final_score: final_score,
      recommendation: derive_recommendation(final_score),
      scored_at: DateTime.utc_now()
    })
  end

  # ── Dimension Calculators ─────────────────────────────────────────────────
  # Each returns a score 0–100.

  defp score_market_potential(%ProductProfile{demand: demand}) when not is_nil(demand) do
    trend_score =
      case demand.demand_trend do
        :growing -> 90
        :stable -> 60
        :declining -> 20
        _ -> 50
      end

    market_size_score =
      case demand.market_size_sar do
        nil -> 50
        size when size > 100_000_000 -> 95
        size when size > 10_000_000 -> 75
        size when size > 1_000_000 -> 55
        _ -> 30
      end

    round((trend_score + market_size_score) / 2)
  end

  defp score_market_potential(_), do: 0

  defp score_financial_viability(%ProductProfile{financials: fin}) when not is_nil(fin) do
    roi_score =
      case fin.roi_pct do
        nil -> 0
        roi when roi > 30 -> 95
        roi when roi > 20 -> 80
        roi when roi > 10 -> 60
        roi when roi > 0 -> 40
        _ -> 10
      end

    payback_score =
      case fin.payback_period_months do
        nil -> 50
        p when p <= 6 -> 100
        p when p <= 12 -> 80
        p when p <= 24 -> 60
        p when p <= 36 -> 40
        _ -> 20
      end

    round((roi_score + payback_score) / 2)
  end

  defp score_financial_viability(_), do: 0

  defp score_supplier_reliability(%ProductProfile{procurement: proc}) when not is_nil(proc) do
    risk_score =
      case proc.procurement_risk_level do
        :low -> 90
        :medium -> 60
        :high -> 20
        _ -> 50
      end

    lead_time_score =
      case proc.lead_time_days do
        nil -> 50
        d when d <= 7 -> 100
        d when d <= 14 -> 85
        d when d <= 30 -> 70
        d when d <= 60 -> 50
        _ -> 25
      end

    round((risk_score + lead_time_score) / 2)
  end

  defp score_supplier_reliability(_), do: 0

  defp score_regulatory_compliance(%ProductProfile{compliance: comp}) when not is_nil(comp) do
    halal_score =
      case comp.halal_status do
        :certified -> 100
        :not_applicable -> 80
        :pending -> 40
        :not_certified -> 0
        _ -> 50
      end

    approvals_score = min(length(comp.regulatory_approvals || []) * 20, 100)

    round((halal_score + approvals_score) / 2)
  end

  defp score_regulatory_compliance(_), do: 0

  defp score_profit_margin(%ProductProfile{pricing: pricing}) when not is_nil(pricing) do
    cond do
      is_nil(pricing.cogs_per_unit) or is_nil(pricing.target_selling_price) ->
        0

      pricing.cogs_per_unit <= 0 ->
        0

      true ->
        margin = Decimal.sub(pricing.target_selling_price, pricing.cogs_per_unit)

        pct =
          Decimal.div(margin, pricing.cogs_per_unit) |> Decimal.mult(100) |> Decimal.to_float()

        cond do
          pct > 50 -> 100
          pct > 30 -> 85
          pct > 20 -> 70
          pct > 10 -> 50
          pct > 0 -> 30
          true -> 0
        end
    end
  end

  defp score_profit_margin(_), do: 0

  defp score_demand_confidence(%ProductProfile{demand: demand}) when not is_nil(demand) do
    forecast_score =
      case demand.monthly_forecast_units do
        nil -> 0
        u when u > 10_000 -> 100
        u when u > 1_000 -> 80
        u when u > 100 -> 60
        _ -> 30
      end

    peak_months = length(demand.peak_season_months || [])
    seasonality_score = if peak_months > 0, do: 80, else: 60

    round((forecast_score + seasonality_score) / 2)
  end

  defp score_demand_confidence(_), do: 0

  defp score_storage_feasibility(%ProductProfile{storage: storage}) when not is_nil(storage) do
    cold_chain_penalty = if storage.requires_cold_chain, do: -20, else: 0
    base = 80 + cold_chain_penalty
    max(base, 0)
  end

  defp score_storage_feasibility(_), do: 0

  defp score_brand_fit(%ProductProfile{brand_marketing: bm}) when not is_nil(bm) do
    channels_score = min(length(bm.marketing_channels || []) * 15, 75)
    design_bonus = if bm.packaging_design_ready, do: 25, else: 0
    min(channels_score + design_bonus, 100)
  end

  defp score_brand_fit(_), do: 0

  defp score_risk_level(%ProductProfile{risk_analysis: risk}) when not is_nil(risk) do
    case risk.overall_risk_level do
      :low -> 100
      :medium -> 70
      :high -> 35
      :critical -> 5
      _ -> 50
    end
  end

  defp score_risk_level(_), do: 0

  defp score_time_to_market(%ProductProfile{procurement: proc}) when not is_nil(proc) do
    case proc.lead_time_days do
      nil -> 50
      d when d <= 14 -> 100
      d when d <= 30 -> 80
      d when d <= 60 -> 60
      d when d <= 90 -> 40
      _ -> 20
    end
  end

  defp score_time_to_market(_), do: 0

  defp score_sustainability(%ProductProfile{packaging: packaging}) when not is_nil(packaging) do
    if packaging.recyclable, do: 100, else: 40
  end

  defp score_sustainability(_), do: 0

  # ── Weighted Total ─────────────────────────────────────────────────────────

  defp calculate_weighted_total(dimensions, weights) do
    default_weights = %{
      market_potential: 0.15,
      financial_viability: 0.15,
      supplier_reliability: 0.12,
      regulatory_compliance: 0.12,
      profit_margin: 0.12,
      demand_confidence: 0.10,
      storage_feasibility: 0.08,
      brand_fit: 0.08,
      risk_level: 0.05,
      time_to_market: 0.02,
      sustainability: 0.01
    }

    w = Map.merge(default_weights, weights)

    total =
      Enum.reduce(dimensions, 0.0, fn {dim, score}, acc ->
        weight = Map.get(w, dim, 0.0)
        acc + score * weight
      end)

    round(total)
  end

  defp derive_recommendation(score) when score >= 80, do: :strongly_recommend
  defp derive_recommendation(score) when score >= 65, do: :recommend
  defp derive_recommendation(score) when score >= 50, do: :conditional
  defp derive_recommendation(score) when score >= 35, do: :caution
  defp derive_recommendation(_score), do: :reject

  defp avg(values) do
    vals = Enum.reject(values, &is_nil/1)

    if vals == [] do
      0
    else
      round(Enum.sum(vals) / length(vals))
    end
  end

  defp safe_int(nil), do: nil
  defp safe_int(%Decimal{} = d), do: d |> Decimal.round(0) |> Decimal.to_integer()
  defp safe_int(n) when is_integer(n), do: n
  defp safe_int(n) when is_float(n), do: round(n)

  defp margin_score(nil), do: 0

  defp margin_score(%Decimal{} = d) do
    pct = Decimal.to_float(d)

    cond do
      pct > 40 -> 95
      pct > 30 -> 85
      pct > 20 -> 70
      pct > 10 -> 50
      true -> 30
    end
  end

  defp invert_risk(nil), do: 50
  defp invert_risk(risk) when risk <= 25, do: 95
  defp invert_risk(risk) when risk <= 50, do: 70
  defp invert_risk(risk) when risk <= 75, do: 40
  defp invert_risk(_), do: 15
end
