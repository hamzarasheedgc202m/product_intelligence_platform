defmodule Pip.Analysis.Workers.ManufacturerDiscoveryWorker do
  @moduledoc """
  Module 08 — Manufacturer Discovery

  Finds Pakistani manufacturers, production facilities, and local producers
  of the product. Checks industrial zones, SMEs, and B2B directories.
  """
  require Logger
  alias Pip.MarketResearch.{Search, Synthesizer}

  def run(product_name, _run_id) do
    Logger.info("ManufacturerDiscoveryWorker: finding manufacturers for #{product_name}")

    evidence =
      try do
        Search.multi_search([
          "#{product_name} manufacturer Pakistan factory",
          "#{product_name} made in Pakistan producer",
          "#{product_name} SMEDA Pakistan production",
          "#{product_name} manufacturer Karachi Lahore Faisalabad"
        ])
      rescue
        e ->
          Logger.warning("ManufacturerDiscoveryWorker: search crashed: #{Exception.message(e)}")
          %{result_count: 0, results: []}
      end

    schema_prompt = """
    Analyze manufacturer data for "#{product_name}" in Pakistan. Return ONLY valid JSON:
    {
      "local_manufacturing_exists": true,
      "manufacturing_scale": "large_scale|medium_scale|cottage_industry|none",
      "main_production_cities": ["Karachi", "Lahore", "Faisalabad"],
      "estimated_local_manufacturers": 5,
      "industrial_zones_relevant": ["SITE Karachi", "Sundar Industrial Estate Lahore"],
      "production_capacity": "sufficient|limited|none",
      "local_vs_imported_ratio": "60% imported, 40% local",
      "quality_standards_available": ["ISO", "PSQCA", "Halal"],
      "oem_white_label_possible": true,
      "minimum_order_kg": 100,
      "production_cost_advantage": "high|medium|low|none",
      "notable_manufacturers": [
        {"name": "Company A", "city": "Karachi", "specialization": "food processing"}
      ],
      "confidence_score": 65,
      "data_quality": "live|partial|limited",
      "key_findings": "2-3 sentences about local manufacturing landscape"
    }
    """

    {:ok, data} =
      Synthesizer.synthesize(product_name, "Manufacturer Discovery", evidence, schema_prompt)

    {:ok, data}
  end
end
