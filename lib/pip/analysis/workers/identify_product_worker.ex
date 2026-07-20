defmodule Pip.Analysis.Workers.IdentifyProductWorker do
  @moduledoc "Module 01 — Product Identification using AI Pakistan market knowledge"
  require Logger
  alias Pip.Analysis.AIClient

  def run(product_name, _run_id) do
    Logger.info("IdentifyProductWorker: classifying #{product_name}")

    prompt = """
    You are a Pakistani market expert. Classify "#{product_name}" for the Pakistani market.

    Return ONLY valid JSON (no markdown):
    {
      "category": "Seeds & Nuts",
      "subcategory": "Specific subcategory name",
      "product_type": "Raw Food / Organic / Health Food / Processed / Commodity",
      "industry": "Food & Beverage / Health & Wellness",
      "keywords": ["#{product_name}", "#{product_name} Pakistan", "buy #{product_name}", "#{product_name} price", "organic #{product_name}"],
      "synonyms": ["alternate name 1", "alternate name 2"],
      "alternate_names": ["other common name"],
      "urdu_name": "Urdu name if applicable",
      "roman_urdu": "Roman Urdu phonetic spelling",
      "hsn_code": "HS tariff code",
      "is_imported": true,
      "is_locally_produced": false,
      "is_perishable": false,
      "is_organic_possible": true,
      "halal_status": "halal",
      "fmcg_category": true,
      "b2b_potential": true,
      "gift_category": false,
      "seasonal_product": false,
      "regulatory_body": "PSQCA / FDA Pakistan / PFA",
      "import_requirements": ["FDA clearance", "Halal certification"],
      "description": "2-3 sentence product description specific to Pakistani market context and consumer habits",
      "data_quality": "live",
      "data_confidence": 92
    }
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, Map.put(data, "synthesis_mode", "ai_classification")}

      {:error, reason} ->
        Logger.warning("IdentifyProductWorker fallback: #{inspect(reason)}")

        {:ok,
         %{
           "category" => "FMCG",
           "subcategory" => product_name,
           "product_type" => "Physical Product",
           "industry" => "Food & Beverage",
           "keywords" => [product_name, "#{product_name} Pakistan"],
           "synonyms" => [],
           "halal_status" => "halal",
           "is_imported" => true,
           "is_organic_possible" => true,
           "description" => "#{product_name} — a product for the Pakistani market.",
           "data_quality" => "minimal",
           "data_confidence" => 40,
           "synthesis_mode" => "fallback"
         }}
    end
  end
end
