defmodule Pip.MarketResearch.Ecommerce.Daraz do
  @moduledoc "Daraz.pk product search — HTML scrape with Google site-search fallback."

  require Logger

  alias Pip.MarketResearch.{HttpClient, PriceAnalyzer}
  alias Pip.MarketResearch.Ecommerce.GoogleSiteSearch

  @search_url "https://www.daraz.pk/catalog/"

  def search(product_name) do
    daraz_listings = try_daraz_scrape(product_name)
    google_listings = try_google_fallback(product_name)

    all =
      (daraz_listings ++ google_listings)
      |> Enum.uniq_by(& &1.url)
      |> Enum.reject(&is_nil(&1.url))

    %{listings: all, platform: "daraz", count: length(all)}
  end

  defp try_daraz_scrape(product_name) do
    url = @search_url <> "?" <> URI.encode_query(%{q: product_name, from: "input"})

    case HttpClient.get(url, timeout: 15_000) do
      {:ok, html} ->
        listings = parse_listings(html)

        if listings == [],
          do: Logger.debug("Daraz scrape returned 0 listings (likely JS-rendered)")

        listings

      _ ->
        []
    end
  rescue
    _ -> []
  end

  defp try_google_fallback(product_name) do
    case GoogleSiteSearch.search(product_name, "daraz.pk", "daraz") do
      %{listings: listings} -> listings
      _ -> []
    end
  rescue
    _ -> []
  end

  defp parse_listings(html) do
    doc =
      try do
        Floki.parse_document!(html)
      rescue
        _ ->
          Logger.warning("Daraz: Failed to parse HTML response")
          {:html, [], []}
      end

    doc
    |> Floki.find("[class*='search'], .gridItem, [data-qa-locator='product-item']")
    |> Enum.take(15)
    |> Enum.flat_map(&parse_product_node/1)
    |> Enum.reject(&is_nil(&1.url))
  end

  defp parse_product_node(node) do
    title =
      node
      |> Floki.find("a[title], .title--wrap, [class*='title']")
      |> Floki.attribute("title")
      |> List.first() ||
        node |> Floki.find("a") |> Floki.text() |> String.trim()

    url =
      node
      |> Floki.find("a[href]")
      |> Floki.attribute("href")
      |> List.first()
      |> absolutize_url()

    price_text =
      node
      |> Floki.find("[class*='price'], .price")
      |> Floki.text()
      |> String.trim()

    if title != "" and url do
      [
        %{
          title: title,
          url: url,
          snippet: price_text,
          platform: "daraz",
          price_pkr: PriceAnalyzer.parse_price(price_text),
          price_text: price_text,
          source: "daraz_scrape"
        }
      ]
    else
      []
    end
  end

  defp absolutize_url(nil), do: nil
  defp absolutize_url("//" <> rest), do: "https://" <> rest
  defp absolutize_url("/" <> path), do: "https://www.daraz.pk/" <> path
  defp absolutize_url("http" <> _ = url), do: url
  defp absolutize_url(url), do: url
end
