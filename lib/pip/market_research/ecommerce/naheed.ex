defmodule Pip.MarketResearch.Ecommerce.Naheed do
  @moduledoc "Naheed.pk product search via Magento searchautocomplete API."

  require Logger

  alias Pip.MarketResearch.{HttpClient, PriceAnalyzer}

  @search_url "https://www.naheed.pk/searchautocomplete/ajax/suggest/"

  def search(product_name) do
    url =
      @search_url <> "?" <> URI.encode_query(%{q: product_name, _: System.system_time(:second)})

    headers = [
      {"x-requested-with", "XMLHttpRequest"},
      {"accept", "application/json"}
    ]

    case HttpClient.get(url, timeout: 12_000, headers: headers) do
      {:ok, body} ->
        listings = parse_response(body)
        %{listings: listings, platform: "naheed", count: length(listings)}

      {:error, reason} ->
        Logger.warning("Naheed search failed: #{inspect(reason)}")
        %{listings: [], platform: "naheed", count: 0}
    end
  end

  defp parse_response(body) when is_binary(body) do
    case Jason.decode(body) do
      {:ok, data} -> extract_products(data)
      _ -> []
    end
  end

  defp parse_response(_), do: []

  defp extract_products(%{"indexes" => indexes}) do
    indexes
    |> Enum.find(&(&1["identifier"] == "magento_catalog_product"))
    |> case do
      %{"items" => items} when is_list(items) ->
        items
        |> Enum.take(15)
        |> Enum.map(&build_listing/1)
        |> Enum.reject(&is_nil/1)

      _ ->
        []
    end
  end

  defp extract_products(_), do: []

  defp build_listing(%{"name" => name, "url" => url} = item) when name != "" and url != "" do
    price_text = item["price"] || ""

    %{
      title: name,
      url: url,
      snippet: price_text,
      platform: "naheed",
      price_pkr: PriceAnalyzer.parse_price(price_text),
      price_text: price_text,
      source: "naheed_api"
    }
  end

  defp build_listing(_), do: nil
end
