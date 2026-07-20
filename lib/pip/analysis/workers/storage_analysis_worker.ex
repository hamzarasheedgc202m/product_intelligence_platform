defmodule Pip.Analysis.Workers.StorageAnalysisWorker do
  @moduledoc "Module 14 — Storage Analysis using AI Pakistan climate knowledge"
  require Logger
  alias Pip.Analysis.AIClient

  def run(product_name, _run_id) do
    Logger.info("StorageAnalysisWorker: storage for #{product_name}")

    prompt = """
    Analyze storage requirements for "#{product_name}" in Pakistan's climate (hot summers 40-50°C in KPK/Punjab,
    monsoon season June-September, Karachi humidity 80-90%). Be specific about Pakistani warehouse conditions.

    Return ONLY valid JSON (no markdown):
    {
      "storage_type": "Dry Storage",
      "storage_temp_min_celsius": 15,
      "storage_temp_max_celsius": 25,
      "storage_temp_label": "Cool & Dry, Below 25°C",
      "humidity_max_percent": 60,
      "shelf_life_months": 18,
      "shelf_life_label": "18 months sealed, 3 months after opening",
      "storage_score": 78,
      "pakistan_climate_challenge": "high",
      "summer_storage_challenge": "high",
      "monsoon_storage_challenge": "moderate",
      "special_requirements": ["away from direct sunlight", "sealed packaging essential", "avoid humidity"],
      "post_opening_shelf_life": "3-4 months in sealed container",
      "warehouse_type_needed": "standard",
      "cold_chain_required": false,
      "refrigeration_at_retail": false,
      "pest_risk": "moderate",
      "typical_storage_losses_percent": 3,
      "karachi_specific_challenge": "High humidity requires extra sealed packaging",
      "lahore_specific_challenge": "Extreme summer heat requires cool storage",
      "recommended_storage_for_pakistan": "Specific storage recommendation for Pakistani warehouse conditions",
      "packaging_for_pakistan_climate": "Moisture-barrier packaging essential for Pakistani climate",
      "key_findings": "2-3 specific sentences about storage requirements in Pakistan",
      "data_quality": "live",
      "data_confidence": 90
    }
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, data}

      {:error, _} ->
        {:ok,
         %{
           "storage_type" => "Dry Storage",
           "storage_temp_label" => "Below 25°C",
           "shelf_life_label" => "12 months",
           "storage_score" => 70,
           "cold_chain_required" => false,
           "key_findings" => "Standard dry storage required for #{product_name} in Pakistan.",
           "data_quality" => "minimal",
           "data_confidence" => 50,
           "synthesis_mode" => "fallback"
         }}
    end
  end
end
