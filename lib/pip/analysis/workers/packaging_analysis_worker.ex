defmodule Pip.Analysis.Workers.PackagingAnalysisWorker do
  @moduledoc "Module 15 — Packaging Analysis for Pakistani market"
  require Logger
  alias Pip.Analysis.AIClient

  def run(product_name, _run_id) do
    Logger.info("PackagingAnalysisWorker: packaging for #{product_name}")

    prompt = """
    Determine the optimal packaging strategy for "#{product_name}" in Pakistani retail market 2025.
    Consider Daraz e-commerce, supermarkets (Metro, Naheed, Carrefour), organic stores, and wholesale.

    Return ONLY valid JSON (no markdown):
    {
      "packaging_score": 78,
      "common_package_sizes": ["100g", "250g", "500g", "1kg", "2kg"],
      "most_popular_size": "500g",
      "most_popular_size_reason": "Best price-value ratio for Pakistani middle-class households",
      "premium_size": "1kg gift box",
      "economy_size": "100g trial pack",
      "packaging_types": ["resealable_stand_up_pouch", "kraft_paper_bag", "glass_jar", "tin_container"],
      "most_recommended_packaging": "resealable_stand_up_pouch",
      "packaging_material": "food_grade_laminated_multilayer",
      "ecommerce_packaging_suitable": true,
      "retail_display_suitable": true,
      "packaging_cost_per_unit_pkr": {"100g": 12, "250g": 18, "500g": 28, "1kg": 42},
      "packaging_as_premium_differentiator": true,
      "eco_packaging_opportunity": true,
      "gift_packaging_potential": true,
      "labeling_requirements": ["product_name", "ingredients", "net_weight", "expiry_date", "halal_certification", "batch_number", "manufacturer_info"],
      "urdu_labeling_required": true,
      "english_labeling_required": true,
      "barcode_type": "EAN-13",
      "psqca_compliance_required": true,
      "recommended_approach": "Start with 250g and 500g resealable pouches for Daraz + supermarket entry",
      "daraz_packaging_notes": "Bubble wrap inner + outer box for safe delivery",
      "key_findings": "2-3 specific sentences about packaging strategy for this product in Pakistan",
      "data_quality": "live",
      "data_confidence": 88
    }
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, data}

      {:error, _} ->
        {:ok,
         %{
           "packaging_score" => 65,
           "common_package_sizes" => ["250g", "500g", "1kg"],
           "most_popular_size" => "500g",
           "most_recommended_packaging" => "resealable_stand_up_pouch",
           "urdu_labeling_required" => true,
           "key_findings" => "Standard FMCG packaging recommended for #{product_name}.",
           "data_quality" => "minimal",
           "data_confidence" => 50,
           "synthesis_mode" => "fallback"
         }}
    end
  end
end
