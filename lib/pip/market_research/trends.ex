defmodule Pip.MarketResearch.Trends do
  @moduledoc """
  Google Trends and demand signal research for Pakistan.
  Uses web search for trend signals when direct Trends API unavailable.
  """

  alias Pip.MarketResearch.Search

  @doc "Gather trend signals for a product in Pakistan."
  def analyze(product_name) do
    queries = [
      "#{product_name} Google Trends Pakistan",
      "#{product_name} demand Pakistan 2024 2025",
      "#{product_name} search volume Pakistan",
      "how many people buy #{product_name} Pakistan"
    ]

    search_data = Search.multi_search(queries)

    related_queries =
      case Search.search("#{product_name} related searches Pakistan", num: 8) do
        {:ok, data} when is_map(data) -> data
        _ -> %{results: []}
      end

    trend_snippets =
      search_data.results
      |> Enum.take(15)
      |> Enum.map(fn r ->
        %{
          title: Map.get(r, :title) || Map.get(r, "title"),
          snippet: Map.get(r, :snippet) || Map.get(r, "snippet"),
          url: Map.get(r, :url) || Map.get(r, "url"),
          source:
            Map.get(r, :source) ||
              Map.get(r, "source") ||
              Map.get(r, :provider) ||
              Map.get(r, "provider") ||
              "unknown"
        }
      end)

    %{
      product_name: product_name,
      trend_snippets: trend_snippets,
      related_search_results: Map.get(related_queries, :results, []),
      search_result_count: search_data.result_count,
      data_quality: if(search_data.result_count > 3, do: "live", else: "partial"),
      fetched_at: DateTime.utc_now() |> DateTime.to_iso8601()
    }
  end
end
