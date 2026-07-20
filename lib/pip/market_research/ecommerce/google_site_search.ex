defmodule Pip.MarketResearch.Ecommerce.GoogleSiteSearch do
  @moduledoc "Searches a specific site via Google HTML scraping for product listings."

  require Logger

  alias Pip.MarketResearch.{HttpClient, PriceAnalyzer}

  @google_url "https://www.google.com/search"

  @doc "Search Google for products on a specific domain."
  def search(product_name, domain, platform_key) do
    query = "#{product_name} price site:#{domain}"
    url = @google_url <> "?" <> URI.encode_query(%{q: query, gl: "pk", hl: "en", num: 10})

    case HttpClient.get(url, timeout: 12_000, max_retries: 0, follow_redirects: true) do
      {:ok, html} when is_binary(html) and byte_size(html) > 500 ->
        listings = parse_google_results(html, platform_key, domain)
        %{listings: listings, platform: platform_key, count: length(listings)}

      {:ok, _html} ->
        %{listings: [], platform: platform_key, count: 0}

      {:error, reason} ->
        Logger.warning("Google site search for #{domain} failed: #{inspect(reason)}")
        %{listings: [], platform: platform_key, count: 0}
    end
  end

  defp parse_google_results(html, platform_key, domain) do
    html
    |> extract_organic_results()
    |> Enum.filter(fn url -> String.contains?(url, domain) end)
    |> Enum.uniq()
    |> Enum.take(10)
    |> Enum.map(fn url ->
      %{
        title: extract_title_from_url(url),
        url: url,
        snippet: nil,
        platform: platform_key,
        price_pkr: PriceAnalyzer.parse_price(html),
        price_text: nil,
        source: "google_site_search"
      }
    end)
  end

  defp extract_organic_results(html) do
    ~r/<a\s+href="\/url\?q=([^&"]+)/
    |> Regex.scan(html)
    |> Enum.map(fn [_, raw_url] ->
      url = URI.decode(raw_url) |> String.trim()

      if valid_result_url?(url) do
        url
      end
    end)
    |> Enum.reject(&is_nil/1)
  end

  defp valid_result_url?(url) do
    url != "" and
      String.starts_with?(url, "http") and
      not String.contains?(url, "google.com") and
      not String.contains?(url, "youtube.com/results")
  end

  defp extract_title_from_url(url) do
    url
    |> URI.parse()
    |> Map.get(:path, "")
    |> Path.basename()
    |> String.replace("-", " ")
    |> String.replace(~r/\.\w+$/, "")
    |> String.capitalize()
  end
end
