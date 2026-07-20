defmodule Pip.Analysis.Workers.SupplierDiscoveryWorker do
  @moduledoc "Module 07 — Supplier Discovery (AI-knowledge fallback when search unavailable)"
  require Logger
  alias Pip.MarketResearch
  alias Pip.MarketResearch.Synthesizer

  def run(product_name, _run_id) do
    Logger.info("SupplierDiscoveryWorker: suppliers for #{product_name}")

    evidence =
      try do
        MarketResearch.search_suppliers(product_name)
      rescue
        e ->
          Logger.warning("SupplierDiscoveryWorker: search crashed: #{Exception.message(e)}")
          %{}
      end

    schema_prompt = """
    Return ONLY valid JSON for supplier discovery of "#{product_name}" in Pakistan:
    {
      "supplier_availability": "good",
      "supplier_score": 75,
      "estimated_suppliers_count": "20-50",
      "supplier_types": {
        "local_manufacturers": true,
        "importers": true,
        "distributors": true,
        "wholesalers": true
      },
      "major_wholesale_markets": ["Jodia Bazaar Karachi", "Shah Alam Market Lahore", "Peshawar Wholesale"],
      "wholesale_price_low_pkr": 650,
      "wholesale_price_high_pkr": 900,
      "wholesale_price_avg_pkr": 750,
      "import_sources": ["Turkey", "Spain", "Morocco"],
      "local_production_available": false,
      "lead_time_days": 3,
      "supply_consistency": "year_round",
      "notable_suppliers": [
        {"company": "Jodia Bazaar Traders", "location": "Karachi", "type": "Wholesaler"},
        {"company": "Lahore Food Imports", "location": "Lahore", "type": "Importer"}
      ],
      "minimum_order_kg": 25,
      "supply_chain_risks": ["currency_fluctuation", "import_duty_changes"],
      "key_findings": "2-3 specific sentences about supplier landscape for this product in Pakistan",
      "data_quality": "estimated",
      "data_confidence": 70
    }
    """

    {:ok, data} =
      Synthesizer.synthesize(product_name, "Supplier Discovery", evidence, schema_prompt)

    {:ok, data}
  end
end
