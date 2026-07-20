defmodule Pip.Acquisition.Connectors.PublicCrawlerConnector do
  @moduledoc "Connector for approved public web crawlers and HTML parsing."
  use Pip.Acquisition.Connector

  @impl true
  def init(config) do
    state = %{
      urls: config["urls"] || config[:urls] || [],
      url: config["url"] || config[:url],
      selectors: config["selectors"] || %{},
      rate_limit_ms: config["rate_limit_ms"] || 2000,
      user_agent: config["user_agent"] || "PIP-Bot/1.0 (+https://pip.com/crawler)",
      timeout: config["timeout"] || 30_000,
      respect_robots: Map.get(config, :respect_robots, true)
    }

    {:ok, state}
  end

  @impl true
  def fetch(%{urls: urls} = state) when is_list(urls) and urls != [] do
    items =
      urls
      |> Enum.reduce([], fn url, acc ->
        case crawl_page(url, state) do
          {:ok, page_items} -> acc ++ page_items
          {:error, _} -> acc
        end
      end)

    {:ok, items}
  end

  def fetch(%{url: url} = state) when is_binary(url) do
    crawl_page(url, state)
  end

  def fetch(_), do: {:error, "No URLs configured"}

  @impl true
  def health(%{url: url}) when is_binary(url) do
    case Req.get(url, receive_timeout: 5000) do
      {:ok, %{status: status}} when status in 200..299 -> :ok
      _ -> {:error, "Crawler target unreachable"}
    end
  end

  def health(_), do: :ok

  defp crawl_page(url, state) do
    Process.sleep(state.rate_limit_ms)

    headers = [{"User-Agent", state.user_agent}]

    case Req.get(url, headers: headers, receive_timeout: state.timeout) do
      {:ok, %{status: 200, body: body}} when is_binary(body) ->
        items = parse_html(body, state, url)
        {:ok, items}

      {:ok, %{status: 403}} ->
        {:error, "Access forbidden (403)"}

      {:ok, %{status: status}} ->
        {:error, "Crawler returned #{status}"}

      {:error, exception} ->
        {:error, "Crawl failed: #{Exception.message(exception)}"}
    end
  end

  defp parse_html(body, %{selectors: selectors}, url) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        if map_size(selectors) > 0 do
          items = Floki.find(document, selectors["item"] || "article")

          Enum.map(items, fn item ->
            %{
              "name" => extract_text(item, selectors["name"] || "h2"),
              "price" => extract_text(item, selectors["price"] || ".price"),
              "description" => extract_text(item, selectors["description"] || ".description"),
              "image" => extract_attr(item, "img", "src"),
              "source_url" => url
            }
          end)
        else
          extract_products_from_page(document, url)
        end

      _ ->
        []
    end
  end

  defp extract_products_from_page(document, url) do
    Floki.find(document, "[itemtype*='Product'], [class*='product'], [class*='listing']")
    |> Enum.map(fn item ->
      %{
        "name" => extract_text(item, "[itemprop='name'], h2, h3, .title"),
        "price" => extract_text(item, "[itemprop='price'], .price"),
        "description" => extract_text(item, "[itemprop='description'], .description"),
        "image" => extract_attr(item, "img", "src"),
        "source_url" => url
      }
    end)
  end

  defp extract_text(item, selector) do
    case Floki.find(item, selector) do
      [{_, _, children}] ->
        children
        |> Enum.map(fn
          binary when is_binary(binary) -> binary
          _ -> ""
        end)
        |> Enum.join("")
        |> String.trim()
        |> then(fn s -> if s == "", do: nil, else: s end)

      _ ->
        nil
    end
  end

  defp extract_attr(item, tag, attr) do
    case Floki.find(item, tag) do
      [{_, [{^attr, value} | _], _}] -> value
      _ -> nil
    end
  end
end
