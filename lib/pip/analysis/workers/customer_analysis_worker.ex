defmodule Pip.Analysis.Workers.CustomerAnalysisWorker do
  @moduledoc "Module 13 — Target Audience Analysis using AI Pakistan market knowledge"
  require Logger
  alias Pip.Analysis.AIClient

  def run(product_name, _run_id) do
    Logger.info("CustomerAnalysisWorker: customer profile for #{product_name}")

    prompt = """
    Analyze the detailed customer profile for "#{product_name}" in Pakistan as of 2025.
    Be SPECIFIC about Pakistani consumer behavior, income levels, and buying habits.

    Return ONLY valid JSON (no markdown):
    {
      "primary_target_audience": "Specific description of primary buyer in Pakistan",
      "audience_description": "2-3 sentence detailed description of the typical Pakistani buyer",
      "age_range_primary": "25-45",
      "age_range_secondary": "45-60",
      "gender_split": {"male": 45, "female": 50, "both": 5},
      "income_segment": "upper_middle",
      "monthly_income_range_pkr": "80,000-200,000",
      "socioeconomic_class": "B+ and A class",
      "lifestyle_segments": ["health_conscious", "fitness_enthusiasts", "health_aware_parents"],
      "psychographic_profile": "Values health, reads nutrition labels, willing to pay premium for quality",
      "purchasing_channel_preference": {"online_daraz": 35, "supermarket": 30, "specialty_store": 20, "local_market": 15},
      "geographic_concentration": ["Karachi", "Lahore", "Islamabad"],
      "tier_1_cities_dominance": true,
      "purchase_frequency": "monthly",
      "avg_basket_size_pkr": 2500,
      "brand_loyalty": "medium",
      "price_sensitivity": "medium",
      "health_awareness_level": "high",
      "gifting_potential": "moderate",
      "need_type": "health_wellness",
      "need_category_explanation": "Specific explanation for Pakistani context",
      "market_applicability": "highly_applicable",
      "market_applicability_reason": "Specific reason why this product fits Pakistani market",
      "digital_savvy": "high",
      "social_media_influence": "high",
      "whatsapp_marketing_effective": true,
      "key_findings": "2-3 specific sentences about target audience in Pakistan",
      "data_quality": "estimated",
      "data_confidence": 82
    }
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, data}

      {:error, _} ->
        {:ok,
         %{
           "primary_target_audience" => "Health-conscious Pakistani consumers",
           "age_range_primary" => "25-45",
           "need_type" => "health_wellness",
           "market_applicability" => "applicable",
           "key_findings" => "Target audience for #{product_name} in Pakistan.",
           "data_quality" => "minimal",
           "data_confidence" => 40,
           "synthesis_mode" => "fallback"
         }}
    end
  end
end
