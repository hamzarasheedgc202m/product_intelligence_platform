defmodule Pip.MarketResearch.FallbackAnalyzer do
  @moduledoc """
  Builds structured analysis from fetched evidence when AI is unavailable.
  Ensures workers complete with real search data even without OpenAI.
  """

  alias Pip.MarketResearch.PriceAnalyzer

  @doc "Build e-commerce analysis from raw fetched evidence."
  def ecommerce(product_name, evidence) do
    listings = Map.get(evidence, :listings, []) |> Enum.take(20)
    stats = Map.get(evidence, :price_stats, PriceAnalyzer.analyze(listings))
    platform_av = Map.get(evidence, :platform_availability, %{})

    %{
      "product_name" => product_name,
      "lowest_price_pkr" => decimal_float(stats.lowest),
      "highest_price_pkr" => decimal_float(stats.highest),
      "average_price_pkr" => decimal_float(stats.average),
      "median_price_pkr" => decimal_float(stats.median),
      "price_range_pkr" => price_range(stats),
      "number_of_sellers" => Map.get(evidence, :sellers_count, length(listings)),
      "platforms_available_count" => Map.get(evidence, :platforms_available_count, 0),
      "platform_availability" => platform_av,
      "market_listings" => Enum.map(listings, &listing_to_map/1),
      "availability_score" =>
        availability_score(length(listings), Map.get(evidence, :platforms_available_count, 0)),
      "market_saturation" => saturation_level(length(listings)),
      "data_quality" => Map.get(evidence, :data_quality, "partial"),
      "data_confidence" => confidence(length(listings)),
      "sources" => sources_from_listings(listings),
      "key_observations" => key_observations(product_name, listings, stats, platform_av),
      "raw_evidence" => evidence,
      "synthesis_mode" => "evidence_only"
    }
  end

  @doc "Build internet search analysis from evidence."
  def internet(product_name, evidence) do
    results = collect_results(evidence)

    %{
      "online_presence_score" => min(length(results) * 8, 90),
      "media_coverage_level" => coverage_level(length(results)),
      "popular_search_terms_pakistan" => [
        product_name,
        "#{product_name} Pakistan",
        "#{product_name} price"
      ],
      "articles_found" => Enum.take(results, 10),
      "content_sentiment" => "neutral",
      "data_quality" => data_quality(results),
      "data_confidence" => confidence(length(results)),
      "sources" => sources_from_results(results),
      "key_findings" =>
        "Found #{length(results)} online references for #{product_name} in Pakistan from live web search.",
      "raw_evidence" => evidence,
      "synthesis_mode" => "evidence_only"
    }
  end

  @doc "Build demand analysis from search evidence."
  def demand(product_name, evidence) do
    results = collect_results(evidence)
    count = length(results)

    %{
      "demand_score" => min(count * 7, 85),
      "demand_level" => demand_level(count),
      "search_frequency" => search_freq(count),
      "monthly_search_estimate" => estimate_monthly_searches(count),
      "purchase_frequency" => "monthly",
      "need_type" => "health_wellness",
      "market_applicability" => if(count >= 3, do: "applicable", else: "niche"),
      "market_applicability_reason" =>
        "Based on #{count} live search results for #{product_name} in Pakistan.",
      "data_quality" => data_quality(results),
      "data_confidence" => confidence(count),
      "sources" => sources_from_results(results),
      "key_findings" => "Demand signals derived from #{count} Pakistan-focused search results.",
      "raw_evidence" => evidence,
      "synthesis_mode" => "evidence_only"
    }
  end

  @doc "Build trends analysis from evidence."
  def trends(product_name, evidence) do
    snippets = Map.get(evidence, :trend_snippets, Map.get(evidence, "trend_snippets", []))

    related =
      Map.get(evidence, :related_search_results, Map.get(evidence, "related_search_results", []))

    all = snippets ++ related

    %{
      "trend_direction" => "stable",
      "trend_score" => min(length(all) * 6, 75),
      "search_volume_estimate" => volume_estimate(length(all)),
      "related_searches" => [
        product_name,
        "#{product_name} benefits",
        "#{product_name} price Pakistan"
      ],
      "data_quality" => data_quality(all),
      "data_confidence" => confidence(length(all)),
      "sources" => sources_from_results(all),
      "key_findings" => "Trend analysis based on #{length(all)} Pakistan search signals.",
      "raw_evidence" => evidence,
      "synthesis_mode" => "evidence_only"
    }
  end

  @doc "Generic fallback for any worker type."
  def generic(product_name, worker_type, evidence) do
    results = collect_results(evidence)

    %{
      "product_name" => product_name,
      "worker_type" => worker_type,
      "findings_count" => length(results),
      "data_quality" => data_quality(results),
      "data_confidence" => confidence(length(results)),
      "sources" => sources_from_results(results),
      "key_findings" =>
        "Analysis for #{product_name} based on #{length(results)} live Pakistan market sources.",
      "raw_evidence" => evidence,
      "synthesis_mode" => "evidence_only"
    }
  end

  # ── Helpers ────────────────────────────────────────────────────────────────

  defp collect_results(%{results: results}) when is_list(results), do: results

  defp collect_results(%{searches: searches}) when is_list(searches) do
    Enum.flat_map(searches, fn s -> Map.get(s, :results, Map.get(s, "results", [])) end)
  end

  defp collect_results(evidence) when is_map(evidence) do
    Enum.flat_map(evidence, fn
      {_k, %{results: r}} when is_list(r) -> r
      {_k, %{"results" => r}} when is_list(r) -> r
      _ -> []
    end)
  end

  defp listing_to_map(l) do
    %{
      "platform" => l[:platform] || l["platform"],
      "title" => l[:title] || l["title"],
      "price_pkr" => decimal_float(l[:price_pkr] || l["price_pkr"]),
      "url" => l[:url] || l["url"]
    }
  end

  defp sources_from_listings(listings) do
    listings
    |> Enum.take(10)
    |> Enum.map(fn l ->
      %{
        "url" => l[:url] || l["url"],
        "title" => l[:title] || l["title"],
        "platform" => l[:platform] || l["platform"]
      }
    end)
    |> Enum.reject(&is_nil(&1["url"]))
  end

  defp sources_from_results(results) do
    results
    |> Enum.take(10)
    |> Enum.map(fn r ->
      %{
        "url" => r[:url] || r["url"],
        "title" => r[:title] || r["title"],
        "platform" => r[:source] || r["source"]
      }
    end)
    |> Enum.reject(&is_nil(&1["url"]))
  end

  defp decimal_float(nil), do: nil
  defp decimal_float(%Decimal{} = d), do: d |> Decimal.round(2) |> Decimal.to_float()
  defp decimal_float(n) when is_number(n), do: n

  defp price_range(%{lowest: nil}), do: "—"
  defp price_range(stats), do: "#{stats.lowest} - #{stats.highest} PKR"

  defp availability_score(listings, platforms) when listings >= 10 or platforms >= 4, do: 85
  defp availability_score(listings, platforms) when listings >= 5 or platforms >= 2, do: 70
  defp availability_score(listings, _) when listings > 0, do: 55
  defp availability_score(_, _), do: 30

  defp saturation_level(n) when n >= 15, do: "high"
  defp saturation_level(n) when n >= 5, do: "medium"
  defp saturation_level(_), do: "low"

  defp coverage_level(n) when n >= 8, do: "high"
  defp coverage_level(n) when n >= 3, do: "moderate"
  defp coverage_level(_), do: "low"

  defp demand_level(n) when n >= 8, do: "high"
  defp demand_level(n) when n >= 4, do: "moderate"
  defp demand_level(_), do: "low"

  defp search_freq(n) when n >= 8, do: "high"
  defp search_freq(n) when n >= 4, do: "moderate"
  defp search_freq(_), do: "low"

  defp volume_estimate(n) when n >= 6, do: "medium"
  defp volume_estimate(_), do: "low"

  defp estimate_monthly_searches(n), do: max(n * 500, 1000)

  defp data_quality(results) when length(results) >= 5, do: "live"
  defp data_quality(results) when length(results) > 0, do: "partial"
  defp data_quality(_), do: "limited"

  defp confidence(n) when n >= 8, do: 75
  defp confidence(n) when n >= 3, do: 55
  defp confidence(_), do: 35

  defp key_observations(product, listings, stats, platform_av) do
    platforms =
      platform_av
      |> Enum.filter(fn {_k, v} -> v end)
      |> Enum.map(fn {k, _} -> k end)
      |> Enum.join(", ")

    platform_summary = if platforms == "", do: "search results", else: platforms

    "Found #{length(listings)} live listings for #{product} on Pakistani platforms (#{platform_summary}). " <>
      "Price range: #{price_range(stats)}."
  end
end
