defmodule Pip.MarketResearch.Search do
  @moduledoc """
  Aggregates web search across providers for Pakistan market research.
  """

  alias Pip.MarketResearch.Search.{Serper, DuckDuckGo, GoogleHTML}

  @pakistan_suffix " pakistan"

  @doc "Build a richer set of query variants for market research."
  def build_query_variants(product_name, opts \\ []) when is_binary(product_name) do
    normalized = String.trim(product_name)

    base_terms =
      normalized
      |> String.downcase()
      |> String.replace(~r/[^a-z0-9\s]/u, " ")
      |> String.trim()
      |> String.split(~r/\s+/)
      |> Enum.reject(&(&1 == ""))

    if Enum.empty?(base_terms) do
      [normalized]
    else
      singular = Enum.join(base_terms, " ")
      plural = pluralize(base_terms)

      [singular, plural]
      |> Kernel.++(core_variants(singular, plural))
      |> Enum.map(&ensure_pakistan_context(&1, opts))
      |> Enum.uniq()
      |> Enum.reject(&(&1 == ""))
      |> Enum.take(20)
    end
  end

  @doc "Search the web with Pakistan context."
  def search(query, opts \\ []) do
    query
    |> build_query_variants(opts)
    |> Enum.reduce_while({:error, :no_results}, fn variant, _acc ->
      case search_with_fallback(variant, opts) do
        {:ok, data} when data.result_count > 0 ->
          {:halt, {:ok, Map.put(data, :data_quality, "live")}}

        {:ok, data} ->
          {:cont, {:ok, Map.put(data, :data_quality, "limited")}}

        %{result_count: 0} ->
          {:cont, {:error, :no_results}}

        %{result_count: n} when n > 0 ->
          {:cont,
           {:ok,
            search_with_fallback(variant, opts) |> elem(1) |> Map.put(:data_quality, "limited")}}

        err ->
          {:cont, err}
      end
    end)
    |> case do
      {:ok, data} -> {:ok, data}
      err -> err
    end
  end

  @doc "Run multiple targeted searches and merge results."
  def multi_search(queries, opts \\ []) do
    results =
      queries
      |> Enum.map(fn q ->
        case search_with_fallback(q, opts) do
          {:ok, data} when data.result_count > 0 ->
            data

          {:ok, data} ->
            data

          _ ->
            %{query: q, result_count: 0, results: []}
        end
      end)

    # Optionally persist raw per-query results
    if Keyword.get(opts, :save_raw, false) do
      Enum.each(results, fn r ->
        try do
          Pip.MarketResearch.Storage.insert_raw_search(%{
            query: r.query,
            provider: r.provider || "unknown",
            result_count: r.result_count || 0,
            results: r.results || [],
            fetched_at: r.fetched_at && DateTime.from_iso8601(r.fetched_at) |> elem(1)
          })
        rescue
          _ -> :ok
        end
      end)
    end

    occurrences = results |> Enum.flat_map(& &1.results)

    # Aggregate occurrences by URL, build a combined result with a relevance score
    aggregated =
      occurrences
      |> Enum.group_by(& &1.url)
      |> Enum.map(fn {url, occs} ->
        first = List.first(occs)

        primary_provider =
          result_field(first, :provider) ||
            List.first(Enum.reject(Enum.map(occs, &result_field(&1, :provider)), &is_nil/1)) ||
            "unknown"

        score =
          occs
          |> Enum.reduce(0.0, fn occ, acc ->
            acc +
              provider_weight(result_field(occ, :provider)) +
              position_bonus(result_field(occ, :position)) +
              snippet_bonus(result_field(occ, :snippet)) +
              price_bonus(result_field(occ, :price_text))
          end)

        %{
          title: result_field(first, :title),
          url: url,
          snippet: result_field(first, :snippet),
          source: result_field(first, :source),
          provider: primary_provider,
          providers: occs |> Enum.map(&result_field(&1, :provider)) |> Enum.uniq(),
          positions: occs |> Enum.map(&result_field(&1, :position)) |> Enum.reject(&is_nil/1),
          price_text: occs |> Enum.map(&result_field(&1, :price_text)) |> Enum.find(& &1),
          score: score
        }
      end)
      |> Enum.reject(fn r -> is_nil(r.url) or r.url == "" end)
      |> Enum.reject(fn r -> is_nil(r.title) or r.title == "" end)
      |> Enum.uniq_by(& &1.url)
      |> Enum.sort_by(& &1.score, :desc)

    aggregated_with_pages =
      if Keyword.get(opts, :save_pages, false) do
        timestamp = DateTime.utc_now() |> DateTime.to_iso8601() |> String.replace(~r/[:\.]/, "-")
        base_dir = Path.join([:code.priv_dir(:pip) |> to_string(), "fetched_pages", timestamp])
        File.mkdir_p!(base_dir)

        Enum.map(aggregated, fn r ->
          case fetch_and_store_page(r.url, base_dir) do
            {:ok, local_path} -> Map.put(r, :local_path, local_path)
            _ -> r
          end
        end)
      else
        aggregated
      end

    # Optionally normalize and persist normalized listings
    if Keyword.get(opts, :save_normalized, false) do
      product_name = Keyword.get(opts, :product_name)

      if is_binary(product_name) and product_name != "" do
        Enum.each(aggregated_with_pages, fn r ->
          try do
            Pip.MarketResearch.Normalize.normalize_and_insert(r, product_name, opts)
          rescue
            _ -> :ok
          end
        end)
      end
    end

    %{
      queries: queries,
      result_count: length(aggregated_with_pages),
      results: aggregated_with_pages,
      searches: results,
      fetched_at: DateTime.utc_now() |> DateTime.to_iso8601(),
      data_quality: if(length(aggregated_with_pages) > 0, do: "live", else: "limited")
    }
  end

  defp fetch_and_store_page(nil, _base_dir), do: {:error, :no_url}

  defp fetch_and_store_page(url, base_dir) do
    # Use the shared HttpClient to fetch the raw page HTML when possible
    case Pip.MarketResearch.HttpClient.get(url) do
      {:ok, body} when is_binary(body) and byte_size(body) > 0 ->
        safe_name =
          url
          |> URI.parse()
          |> Map.get(:host, "unknown")
          |> String.replace(~r/[^a-z0-9\-\.]/i, "-")

        file_name =
          :crypto.hash(:sha256, url)
          |> Base.encode16(case: :lower)
          |> String.slice(0, 16)
          |> Kernel.<>(".html")

        path = Path.join(base_dir, "#{safe_name}-#{file_name}")

        case File.write(path, body) do
          :ok -> {:ok, path}
          err -> err
        end

      _ ->
        {:error, :fetch_failed}
    end
  end

  defp provider_weight("serper"), do: 5.0
  defp provider_weight("google"), do: 5.0
  defp provider_weight("duckduckgo"), do: 3.0
  defp provider_weight(_), do: 1.0

  defp result_field(result, key) when is_map(result) do
    Map.get(result, key) || Map.get(result, Atom.to_string(key))
  end

  defp position_bonus(pos) when is_integer(pos) and pos >= 0 do
    # Higher rank (lower position) receives more points
    max(0.0, 3.0 - Kernel.min(pos, 3))
  end

  defp position_bonus(_), do: 0.0

  defp snippet_bonus(snippet) when is_binary(snippet) and snippet != "", do: 1.0
  defp snippet_bonus(_), do: 0.0

  defp price_bonus(price) when is_binary(price) and price != "", do: 1.5
  defp price_bonus(_), do: 0.0

  @doc "Search with Serper → DuckDuckGo → Google HTML fallback chain."
  def search_with_fallback(query, opts \\ []) do
    full_query = ensure_pakistan_context(query, opts)

    case Serper.search(full_query, opts) do
      {:ok, data} when data.result_count > 0 ->
        {:ok, data}

      _ ->
        case DuckDuckGo.search(full_query, opts) do
          {:ok, data} when data.result_count > 0 ->
            {:ok, data}

          _ ->
            # Last resort: direct Google HTML scraping
            case GoogleHTML.search(full_query, opts) do
              {:ok, data} when data.result_count > 0 ->
                {:ok, data}

              _ ->
                # Return empty result instead of error — callers handle empty gracefully
                %{result_count: 0, results: [], query: full_query, provider: "none"}
            end
        end
    end
  end

  defp core_variants(singular, plural) do
    [
      "#{singular} price",
      "#{plural} price",
      "#{singular} supplier",
      "#{plural} supplier",
      "#{singular} wholesale",
      "#{plural} wholesale",
      "#{singular} importer",
      "#{plural} importer",
      "#{singular} distributor",
      "#{plural} distributor",
      "#{singular} manufacturer",
      "#{plural} manufacturer",
      "#{singular} buy online",
      "#{plural} buy online",
      "#{singular} reviews",
      "#{plural} reviews",
      "#{singular} market",
      "#{plural} market",
      "#{singular} demand",
      "#{plural} demand",
      "#{singular} daraz",
      "#{plural} daraz",
      "#{singular} metro",
      "#{plural} metro"
    ]
  end

  defp pluralize(base_terms) do
    case List.pop_at(base_terms, -1) do
      {nil, _} ->
        ""

      {last, rest} ->
        plural_last = if String.ends_with?(last, "s"), do: last, else: last <> "s"
        Enum.join(rest ++ [plural_last], " ")
    end
  end

  defp ensure_pakistan_context(query, opts) do
    if Keyword.get(opts, :skip_pakistan_suffix, false) do
      query
    else
      if String.contains?(String.downcase(query), "pakistan") do
        query
      else
        query <> @pakistan_suffix
      end
    end
  end
end
