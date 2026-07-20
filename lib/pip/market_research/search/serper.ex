defmodule Pip.MarketResearch.Search.Serper do
  @moduledoc "Google search via Serper API (Pakistan geo)."

  alias Pip.MarketResearch.HttpClient

  @search_url "https://google.serper.dev/search"
  @shopping_url "https://google.serper.dev/shopping"
  @news_url "https://google.serper.dev/news"

  def configured?, do: api_key() != nil

  def search(query, opts \\ []) do
    with key when is_binary(key) <- api_key(),
         {:ok, body} <-
           HttpClient.post_json(
             endpoint(opts),
             %{
               q: query,
               gl: "pk",
               hl: "en",
               num: Keyword.get(opts, :num, 10)
             },
             headers: [{"X-API-KEY", key}]
           ) do
      {:ok, normalize(body, query)}
    else
      nil -> {:error, :serper_not_configured}
      err -> err
    end
  end

  defp endpoint(opts) do
    case Keyword.get(opts, :type, :web) do
      :shopping -> @shopping_url
      :news -> @news_url
      _ -> @search_url
    end
  end

  defp api_key do
    Application.get_env(:pip, :market_research)[:serper_api_key] ||
      System.get_env("SERPER_API_KEY")
  end

  defp normalize(body, query) when is_map(body) do
    organic =
      (body["organic"] || body["shopping"] || [])
      |> Enum.map(fn item ->
        %{
          title: item["title"],
          url: item["link"] || item["productUrl"],
          snippet: item["snippet"] || item["description"],
          provider: "serper",
          source: item["source"] || host_from_url(item["link"] || item["productUrl"]),
          price_text: item["price"] || extract_price(item["snippet"] || ""),
          position: item["position"]
        }
      end)

    %{
      provider: "serper",
      query: query,
      result_count: length(organic),
      results: organic,
      fetched_at: DateTime.utc_now() |> DateTime.to_iso8601()
    }
  end

  defp host_from_url(nil), do: nil

  defp host_from_url(%URI{host: host}) when is_binary(host), do: host
  defp host_from_url(%URI{}), do: nil

  defp extract_price(text) when is_binary(text) do
    case Regex.run(~r/Rs\.?\s*([\d,]+(?:\.\d+)?)/i, text) do
      [_, amount] -> "Rs. #{amount}"
      _ -> nil
    end
  end

  defp extract_price(_), do: nil
end
