defmodule Pip.Analysis.Workers.EcommerceSearchWorker do
  @moduledoc """
  Module 04 — Pakistani E-Commerce Search

  Searches Daraz, Metro, Naheed, Carrefour, Al Fatah, HumMart, Green Valley.
  Uses parallel search with per-query timeout to complete within 90s.
  Falls back to FallbackAnalyzer with real search evidence when AI is unavailable.
  """
  require Logger
  alias Pip.MarketResearch
  alias Pip.MarketResearch.FallbackAnalyzer
  alias Pip.Analysis.AIClient

  @global_timeout_ms 80_000

  def run(product_name, _run_id) do
    Logger.info("EcommerceSearchWorker: searching Pakistani e-commerce for #{product_name}")

    # Run search with global timeout protection
    task = Task.async(fn -> search_with_timeout(product_name) end)

    case Task.yield(task, @global_timeout_ms) || Task.shutdown(task, :brutal_kill) do
      {:ok, result} ->
        result

      _ ->
        Logger.warning("EcommerceSearchWorker: global timeout — using FallbackAnalyzer")
        {:ok, FallbackAnalyzer.ecommerce(product_name, %{results: []})}
    end
  end

  defp search_with_timeout(product_name) do
    evidence = MarketResearch.search_ecommerce(product_name)
    has_real_data = (evidence[:listings_count] || 0) > 0

    if has_real_data do
      Logger.info("EcommerceSearchWorker: found #{evidence[:listings_count]} real listings")
      synthesize_from_real_data(product_name, evidence)
    else
      Logger.info(
        "EcommerceSearchWorker: no real listings — using FallbackAnalyzer with search evidence"
      )

      # Use FallbackAnalyzer to build structured data from whatever evidence we collected
      {:ok, FallbackAnalyzer.ecommerce(product_name, evidence)}
    end
  end

  defp synthesize_from_real_data(product_name, evidence) do
    schema_prompt = build_schema_prompt()

    evidence_json =
      Jason.encode!(
        %{
          listings: evidence[:listings] |> Enum.take(20),
          price_stats: evidence[:price_stats],
          platform_availability: evidence[:platform_availability],
          listings_count: evidence[:listings_count]
        },
        pretty: false
      )
      |> String.slice(0, 6000)

    prompt = """
    Analyze these REAL Pakistani e-commerce listings for "#{product_name}" and return JSON:

    #{evidence_json}

    #{schema_prompt}
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, Map.put(data, "synthesis_mode", "ai_with_real_listings")}

      {:error, _} ->
        Logger.info(
          "EcommerceSearchWorker: AI synthesis unavailable — using FallbackAnalyzer with real listings"
        )

        {:ok, FallbackAnalyzer.ecommerce(product_name, evidence)}
    end
  end

  defp build_schema_prompt do
    """
    Return ONLY this exact JSON structure (no markdown):
    {
      "lowest_price_pkr": 850,
      "highest_price_pkr": 2400,
      "average_price_pkr": 1450,
      "median_price_pkr": 1350,
      "price_range_pkr": "Rs. 850 – Rs. 2,400",
      "number_of_sellers": 35,
      "platforms_available_count": 4,
      "market_saturation": "medium",
      "availability_score": 72,
      "all_sellers_price_range": "Rs. 850 – Rs. 2,400 per 500g on Pakistani platforms",
      "market_listings": [
        {
          "platform": "Daraz",
          "title": "Product Name 500g - Brand",
          "price_pkr": 1250,
          "price_text": "Rs. 1,250",
          "url": "https://www.daraz.pk/products/example",
          "brand": "Brand Name",
          "rating": 4.2,
          "reviews": 145
        },
        {
          "platform": "Metro Online",
          "title": "Product Name 1kg - Premium",
          "price_pkr": 2200,
          "price_text": "Rs. 2,200",
          "url": "https://metro-online.pk/product/example",
          "brand": "Premium Brand",
          "rating": 4.5,
          "reviews": 89
        }
      ],
      "platform_availability": {
        "daraz": true,
        "metro": true,
        "naheed": false,
        "carrefour": true,
        "imtiaz": false,
        "alfatah": false
      },
      "top_brands_pakistan": ["Brand1", "Brand2", "Brand3"],
      "common_package_sizes": ["250g", "500g", "1kg"],
      "most_popular_package": "500g",
      "organic_variant_available": true,
      "customer_reviews_sentiment": "positive",
      "avg_rating": 4.3,
      "key_observations": "2-3 specific sentences about this product on Pakistani e-commerce",
      "data_quality": "estimated",
      "data_confidence": 72
    }
    """
  end
end
