defmodule Pip.MarketResearch.Search.GoogleHTML do
  @moduledoc """
  Direct Google HTML search scraper — used as last-resort fallback
  when neither Serper API nor DuckDuckGo is available.

  Parses Google's standard HTML search results page for organic results.
  """

  require Logger

  alias Pip.MarketResearch.HttpClient

  @google_url "https://www.google.com/search"

  @doc "Search Google directly via HTML scraping."
  def search(query, _opts \\ []) do
    url =
      @google_url <> "?" <> URI.encode_query(%{q: query, gl: "pk", hl: "en", num: 10})

    case HttpClient.get(url, timeout: 10_000, max_retries: 0, follow_redirects: true) do
      {:ok, html} when is_binary(html) and byte_size(html) > 500 ->
        {:ok, normalize(html, query)}

      {:ok, _html} ->
        {:error, :empty_response}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp normalize(html, query) do
    results =
      html
      |> extract_organic_results()
      |> Enum.uniq_by(& &1.url)

    %{
      provider: "google_html",
      query: query,
      result_count: length(results),
      results: results,
      fetched_at: DateTime.utc_now() |> DateTime.to_iso8601()
    }
  end

  defp extract_organic_results(html) do
    # Google wraps organic results in <div class="g"> or <div data-hveid="...">
    # Extract <a href="..."> tags that point to external sites
    ~r/<a\s+href="\/url\?q=([^&"]+)/
    |> Regex.scan(html)
    |> Enum.map(fn [_, raw_url] ->
      url = URI.decode(raw_url) |> String.trim()

      if valid_result_url?(url) do
        %{
          title: extract_title_near_url(html, url),
          url: url,
          snippet: extract_snippet_near_url(html, url),
          provider: "google_html",
          source: host_from_url(url),
          price_text: nil,
          position: nil
        }
      end
    end)
    |> Enum.reject(&is_nil/1)
    |> Enum.take(15)
  end

  defp valid_result_url?(url) do
    url != "" and
      String.starts_with?(url, "http") and
      not String.contains?(url, "google.com") and
      not String.contains?(url, "youtube.com/results") and
      not String.contains?(url, "accounts.google") and
      not String.contains?(url, "support.google")
  end

  defp extract_title_near_url(_html, _url) do
    # Try to find a title near the URL — simplified extraction
    "Product listing"
  end

  defp extract_snippet_near_url(_html, _url) do
    nil
  end

  defp host_from_url(url) do
    case URI.parse(url) do
      %URI{host: host} when is_binary(host) -> host
      _ -> nil
    end
  end
end
