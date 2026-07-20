defmodule Pip.MarketResearch.Ecommerce do
  @moduledoc """
  Searches Pakistani e-commerce platforms for product listings and prices.
  Runs all platform scrapers in parallel with per-platform timeout.
  Platforms: Daraz, Naheed, Metro, Imtiaz, Google Shopping.
  """

  alias Pip.MarketResearch.{Search, Search.Serper, PriceAnalyzer}
  alias Pip.MarketResearch.Ecommerce.{Daraz, Naheed, Metro, Imtiaz}
  require Logger

  @platforms [
    %{key: "daraz", name: "Daraz.pk", domain: "daraz.pk"},
    %{key: "naheed", name: "Naheed.pk", domain: "naheed.pk"},
    %{key: "metro", name: "Metro Online", domain: "metro-online.pk"},
    %{key: "imtiaz", name: "Imtiaz Super Market", domain: "imtiaz.com.pk"}
  ]

  @platform_timeout_ms 18_000

  @doc "Search all Pakistani e-commerce platforms for a product."
  def search_product(product_name) do
    # Start all platform scrapers in parallel with individual timeouts
    tasks = %{
      daraz: Task.async(fn -> safe_platform_search(&Daraz.search/1, product_name) end),
      naheed: Task.async(fn -> safe_platform_search(&Naheed.search/1, product_name) end),
      metro: Task.async(fn -> safe_platform_search(&Metro.search/1, product_name) end),
      imtiaz: Task.async(fn -> safe_platform_search(&Imtiaz.search/1, product_name) end),
      web: Task.async(fn -> safe_web_search(product_name) end)
    }

    # Collect results with per-task timeout
    results =
      tasks
      |> Enum.map(fn {key, task} ->
        case Task.yield(task, @platform_timeout_ms) || Task.shutdown(task, :brutal_kill) do
          {:ok, data} -> {key, data}
          _ -> {key, %{listings: [], platform: to_string(key), count: 0}}
        end
      end)
      |> Map.new()

    # Merge all listings
    all_listings =
      []
      |> Kernel.++(Map.get(results.daraz, :listings, []))
      |> Kernel.++(Map.get(results.naheed, :listings, []))
      |> Kernel.++(Map.get(results.metro, :listings, []))
      |> Kernel.++(Map.get(results.imtiaz, :listings, []))
      |> Kernel.++(Map.get(results.web, :listings, []))
      |> Enum.uniq_by(& &1.url)
      |> Enum.reject(&is_nil(&1.url))

    price_stats = PriceAnalyzer.analyze(all_listings)
    platform_summary = summarize_by_platform(all_listings)

    %{
      product_name: product_name,
      platforms: @platforms,
      listings: all_listings,
      listings_count: length(all_listings),
      platform_availability: platform_summary,
      platforms_available_count: Enum.count(platform_summary, fn {_, v} -> v end),
      price_stats: price_stats,
      lowest_price_pkr: price_stats.lowest,
      highest_price_pkr: price_stats.highest,
      average_price_pkr: price_stats.average,
      sellers_count: length(Enum.uniq_by(all_listings, & &1.platform)),
      data_quality: data_quality(all_listings),
      fetched_at: DateTime.utc_now() |> DateTime.to_iso8601(),
      sources:
        Enum.take(all_listings, 20)
        |> Enum.map(&%{url: &1.url, title: &1.title, platform: &1.platform})
    }
  end

  defp safe_platform_search(search_fn, product_name) do
    try do
      search_fn.(product_name)
    rescue
      e ->
        Logger.warning("Platform search failed: #{inspect(e)}")
        %{listings: [], platform: "unknown", count: 0}
    catch
      :exit, _ ->
        %{listings: [], platform: "unknown", count: 0}
    end
  end

  defp safe_web_search(product_name) do
    queries = ["#{product_name} price Pakistan buy online"]

    web_data =
      queries
      |> Task.async_stream(
        fn query ->
          try do
            case Search.search_with_fallback(query) do
              {:ok, data} -> data
              _ -> %{result_count: 0, results: []}
            end
          rescue
            _ -> %{result_count: 0, results: []}
          catch
            :exit, _ -> %{result_count: 0, results: []}
          end
        end,
        timeout: 15_000,
        on_timeout: :kill_task
      )
      |> Enum.reduce(%{result_count: 0, results: []}, fn
        {:ok, %{result_count: n, results: r}}, acc when n > 0 ->
          %{acc | result_count: acc.result_count + n, results: acc.results ++ r}

        {:ok, _}, acc ->
          acc

        {:exit, _}, acc ->
          acc
      end)

    shopping_data =
      case Serper.search("#{product_name} Pakistan", type: :shopping, num: 10) do
        {:ok, data} -> data
        _ -> %{result_count: 0, results: []}
      end

    listings =
      []
      |> Kernel.++(extract_listings(web_data, "web_search"))
      |> Kernel.++(extract_listings(shopping_data, "google_shopping"))

    %{listings: listings, platform: "web", count: length(listings)}
  end

  defp extract_listings(%{results: results}, source) do
    Enum.map(results, fn r ->
      platform = detect_platform(r.url)

      %{
        title: r.title,
        url: r.url,
        snippet: r.snippet,
        platform: platform,
        price_pkr: PriceAnalyzer.parse_price(r.price_text || r.snippet || ""),
        price_text: r.price_text,
        source: source
      }
    end)
    |> Enum.reject(&is_nil(&1.platform))
  end

  defp extract_listings(_, _), do: []

  defp detect_platform(nil), do: nil

  defp detect_platform(url) do
    host = url |> URI.parse() |> Map.get(:host, "") |> String.downcase()

    cond do
      String.contains?(host, "daraz") -> "daraz"
      String.contains?(host, "naheed") -> "naheed"
      String.contains?(host, "metro") -> "metro"
      String.contains?(host, "imtiaz") -> "imtiaz"
      String.contains?(host, ".pk") -> host
      true -> nil
    end
  end

  defp summarize_by_platform(listings) do
    found_platforms = listings |> Enum.map(& &1.platform) |> Enum.uniq() |> MapSet.new()

    Map.new(@platforms, fn p ->
      {p.key, MapSet.member?(found_platforms, p.key) || platform_in_listings?(listings, p.domain)}
    end)
  end

  defp platform_in_listings?(listings, domain) do
    Enum.any?(listings, fn l ->
      l.url && String.contains?(String.downcase(l.url), domain)
    end)
  end

  defp data_quality(listings) when length(listings) >= 5, do: "live"
  defp data_quality(listings) when length(listings) > 0, do: "partial"
  defp data_quality(_), do: "estimated"
end
