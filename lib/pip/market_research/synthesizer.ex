defmodule Pip.MarketResearch.Synthesizer do
  @moduledoc """
  AI-first synthesis engine for Pakistan market research.

  Strategy:
  1. Try web search to gather real evidence
  2. If evidence found → AI synthesizes from real data  
  3. If no evidence found → AI uses its Pakistan market knowledge directly
  4. Always returns meaningful data — never empty results

  This ensures every module produces useful output even when
  DuckDuckGo/Serper is unavailable or rate-limited.
  """

  require Logger

  alias Pip.Analysis.AIClient
  alias Pip.MarketResearch.FallbackAnalyzer

  @doc """
  Synthesizes structured analysis from evidence + AI.
  Always returns {:ok, map} — never fails completely.

  Strategy:
  1. If real evidence exists → try AI synthesis with evidence → fallback to FallbackAnalyzer
  2. If no evidence → try AI knowledge mode → fallback to FallbackAnalyzer generic
  3. FallbackAnalyzer builds structured data from raw search results without AI
  """
  def synthesize(product_name, worker_type, evidence, json_schema_prompt) do
    has_evidence = has_real_evidence?(evidence)

    if has_evidence do
      Logger.info(
        "Synthesizer: #{worker_type} — synthesizing with #{count_results(evidence)} real results"
      )

      synthesize_with_evidence(product_name, worker_type, evidence, json_schema_prompt)
    else
      Logger.info("Synthesizer: #{worker_type} — no web results, using AI Pakistan knowledge")
      synthesize_from_knowledge(product_name, worker_type, json_schema_prompt)
    end
  end

  # ── Private ────────────────────────────────────────────────────────────────

  defp synthesize_with_evidence(product_name, worker_type, evidence, json_schema_prompt) do
    evidence_json = encode_evidence(evidence)

    prompt = """
    You are a senior Pakistani market research AI for the Product Intelligence Platform.

    PRODUCT: "#{product_name}"
    ANALYSIS MODULE: #{worker_type}
    MARKET: Pakistan only (PKR currency, Pakistani consumers, Pakistani platforms)
    CURRENT YEAR: 2025

    Below is REAL fetched market evidence from web search. Base your analysis on this evidence.
    Where evidence supports specific numbers, use them. Supplement gaps with your Pakistan market knowledge.

    === FETCHED EVIDENCE ===
    #{evidence_json}
    === END EVIDENCE ===

    #{json_schema_prompt}

    RULES:
    - All prices in PKR
    - Focus exclusively on Pakistan market
    - Include "data_quality": "live" since real evidence was found
    - Include "data_confidence": 75-95 based on evidence strength
    - Include "sources": array of {url, title} from evidence (max 10)
    - Return ONLY valid JSON, no markdown
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, data |> Map.put("synthesis_mode", "ai_with_evidence")}

      {:error, reason} ->
        Logger.warning(
          "Synthesizer: AI with evidence failed for #{worker_type}: #{inspect(reason)} — using FallbackAnalyzer with real evidence"
        )

        {:ok, fallback_from_evidence(worker_type, product_name, evidence)}
    end
  end

  defp synthesize_from_knowledge(product_name, worker_type, json_schema_prompt) do
    prompt = """
    You are a senior Pakistani market research AI with expert knowledge of Pakistan's
    consumer market, e-commerce, FMCG, food sector, and business landscape as of 2025.

    PRODUCT: "#{product_name}"
    ANALYSIS MODULE: #{worker_type}
    MARKET: Pakistan only (PKR currency)

    Using your comprehensive knowledge of Pakistan's market, provide a detailed and REALISTIC
    analysis. Be specific with Pakistani platforms (Daraz, Metro, Naheed, Carrefour Pakistan,
    Al Fatah, Imtiaz), Pakistani cities (Karachi, Lahore, Islamabad, Faisalabad, Rawalpindi),
    Pakistani pricing in PKR (2025 rates), Pakistani consumer behavior, and Pakistani supply chains.

    For "#{product_name}" specifically:
    - Research what you know about this product in Pakistan
    - Provide realistic 2025 PKR prices based on Pakistani market rates
    - Identify actual Pakistani brands and suppliers if they exist
    - Describe actual Pakistani consumer demand patterns
    - Reference actual Pakistani e-commerce availability

    #{json_schema_prompt}

    RULES:
    - All prices must be in PKR (Pakistani Rupees), realistic for 2025
    - All analysis must be Pakistan-specific
    - Include "data_quality": "estimated" (AI knowledge-based)
    - Include "data_confidence": 65-80 (AI estimation)
    - Include "sources": [] (no web sources available)
    - Be specific and realistic — not generic
    - Return ONLY valid JSON, no markdown, no explanation
    """

    case AIClient.ask_json(prompt) do
      {:ok, data} ->
        {:ok, data |> Map.put("synthesis_mode", "ai_knowledge")}

      {:error, reason} ->
        Logger.warning(
          "Synthesizer: AI knowledge mode also failed for #{worker_type}: #{inspect(reason)} — using FallbackAnalyzer generic"
        )

        {:ok, FallbackAnalyzer.generic(product_name, worker_type, %{})}
    end
  end

  defp has_real_evidence?(%{result_count: n}) when n > 0, do: true
  defp has_real_evidence?(%{"result_count" => n}) when is_integer(n) and n > 0, do: true
  defp has_real_evidence?(%{listings_count: n}) when n > 0, do: true
  defp has_real_evidence?(%{"listings_count" => n}) when is_integer(n) and n > 0, do: true

  defp has_real_evidence?(%{listings: listings}) when is_list(listings) and listings != [],
    do: true

  defp has_real_evidence?(%{"listings" => listings}) when is_list(listings) and listings != [],
    do: true

  defp has_real_evidence?(%{results: results}) when is_list(results) and results != [], do: true

  defp has_real_evidence?(%{"results" => results}) when is_list(results) and results != [],
    do: true

  defp has_real_evidence?(%{searches: searches}) do
    Enum.any?(searches, fn s ->
      (Map.get(s, :result_count, 0) || Map.get(s, "result_count", 0)) > 0 or
        length(Map.get(s, :results, Map.get(s, "results", []))) > 0
    end)
  end

  defp has_real_evidence?(_), do: false

  defp count_results(%{result_count: n}), do: n
  defp count_results(%{listings_count: n}), do: n
  defp count_results(_), do: 0

  defp encode_evidence(evidence) do
    try do
      Jason.encode!(evidence, pretty: false) |> String.slice(0, 8000)
    rescue
      _ -> "{}"
    end
  end

  @doc false
  defp fallback_from_evidence(worker_type, product_name, evidence) do
    result =
      case worker_type do
        "Google Search Analysis" ->
          FallbackAnalyzer.internet(product_name, evidence)

        "Pakistani E-Commerce" ->
          FallbackAnalyzer.ecommerce(product_name, evidence)

        "Wholesale Market" ->
          FallbackAnalyzer.demand(product_name, evidence)

        "Google Trends" ->
          FallbackAnalyzer.trends(product_name, evidence)

        "Market Demand" ->
          FallbackAnalyzer.demand(product_name, evidence)

        _ ->
          FallbackAnalyzer.generic(product_name, worker_type, evidence)
      end

    Map.put(result, "synthesis_mode", "evidence_only_with_fallback")
  end
end
