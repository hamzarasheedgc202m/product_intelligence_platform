defmodule Pip.MarketResearch.Search.DuckDuckGo do
  @moduledoc "Fallback web search via DuckDuckGo HTML (no API key required)."

  require Logger

  alias Pip.MarketResearch.HttpClient

  @base_url "https://html.duckduckgo.com/html/"

  def search(query, _opts \\ []) do
    # DuckDuckGo HTML endpoint works more reliably with POST
    case HttpClient.post_form(@base_url, %{q: query}) do
      {:ok, html} ->
        {:ok, normalize(html, query)}

      {:error, _} ->
        # Fallback to GET
        url = @base_url <> "?" <> URI.encode_query(%{q: query})

        case HttpClient.get(url) do
          {:ok, html} -> {:ok, normalize(html, query)}
          err -> err
        end
    end
  end

  defp normalize(html, query) when is_binary(html) do
    doc =
      try do
        Floki.parse_document!(html)
      rescue
        _ ->
          Logger.warning("DuckDuckGo: Failed to parse HTML response")
          {:html, [], []}
      end

    results =
      doc
      |> Floki.find(".result, .web-result, .result__body")
      |> Enum.take(15)
      |> Enum.flat_map(&parse_result_node/1)
      |> Enum.reject(&(&1.title == "" or is_nil(&1.url)))
      |> Enum.uniq_by(& &1.url)

    %{
      provider: "duckduckgo",
      query: query,
      result_count: length(results),
      results: results,
      fetched_at: DateTime.utc_now() |> DateTime.to_iso8601()
    }
  end

  defp parse_result_node(node) do
    title =
      node
      |> Floki.find(".result__a, a.result__a")
      |> Floki.text()
      |> String.trim()

    raw_url =
      node
      |> Floki.find(".result__a, a.result__a")
      |> Floki.attribute("href")
      |> List.first()

    snippet =
      node
      |> Floki.find(".result__snippet, .result__extras")
      |> Floki.text()
      |> String.trim()

    url = clean_ddg_url(raw_url)

    if title != "" and url do
      [
        %{
          title: title,
          url: url,
          snippet: snippet,
          provider: "duckduckgo",
          source: host_from_url(url),
          price_text: extract_price(snippet),
          position: nil
        }
      ]
    else
      []
    end
  end

  defp clean_ddg_url(nil), do: nil
  defp clean_ddg_url(""), do: nil

  defp clean_ddg_url("//duckduckgo.com/l/?uddg=" <> rest) do
    rest
    |> URI.decode()
    |> String.split("&")
    |> List.first()
    |> normalize_url()
  end

  defp clean_ddg_url("/l/?uddg=" <> rest) do
    rest
    |> URI.decode()
    |> String.split("&")
    |> List.first()
    |> normalize_url()
  end

  defp clean_ddg_url(url), do: normalize_url(url)

  defp normalize_url(nil), do: nil
  defp normalize_url(""), do: nil

  defp normalize_url("http://" <> _ = url), do: url
  defp normalize_url("https://" <> _ = url), do: url
  defp normalize_url("//" <> rest), do: "https://" <> rest
  defp normalize_url(url), do: url

  defp host_from_url(nil), do: nil

  defp host_from_url(url) do
    case URI.parse(url) do
      %URI{host: host} when is_binary(host) -> host
      _ -> nil
    end
  end

  defp extract_price(text) do
    case Regex.run(~r/Rs\.?\s*([\d,]+(?:\.\d+)?)/i, text) do
      [_, amount] -> "Rs. #{amount}"
      _ -> nil
    end
  end
end
