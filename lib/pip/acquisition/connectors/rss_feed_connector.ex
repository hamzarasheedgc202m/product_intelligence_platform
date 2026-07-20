defmodule Pip.Acquisition.Connectors.RSSFeedConnector do
  @moduledoc "Connector for RSS/Atom product feeds."
  use Pip.Acquisition.Connector

  @impl true
  def init(config) do
    state = %{
      url: config["url"] || config[:url],
      timeout: config["timeout"] || 30_000,
      feed_type: config["feed_type"] || "auto"
    }

    {:ok, state}
  end

  @impl true
  def fetch(%{url: url} = state) do
    case Req.get(url, receive_timeout: state.timeout) do
      {:ok, %{status: 200, body: body}} when is_binary(body) ->
        items = parse_feed(body, state)
        {:ok, items}

      {:ok, %{status: status}} ->
        {:error, "RSS feed returned #{status}"}

      {:error, exception} ->
        {:error, "RSS feed request failed: #{Exception.message(exception)}"}
    end
  end

  @impl true
  def health(%{url: url}) do
    case Req.get(url, receive_timeout: 5000) do
      {:ok, %{status: status}} when status in 200..299 -> :ok
      _ -> {:error, "RSS feed unreachable"}
    end
  end

  defp parse_feed(body, _state) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        items = Floki.find(document, "item") ++ Floki.find(document, "entry")
        Enum.map(items, &parse_feed_item/1)

      _ ->
        []
    end
  end

  defp parse_feed_item(item) do
    %{
      "title" => extract_text(item, "title"),
      "description" => extract_text(item, "description") || extract_text(item, "summary"),
      "link" => extract_link(item),
      "pub_date" => extract_text(item, "pubDate") || extract_text(item, "updated"),
      "category" => extract_text(item, "category"),
      "author" => extract_text(item, "author") || extract_text(item, "dc:creator"),
      "content" => extract_text(item, "content:encoded") || extract_text(item, "content")
    }
  end

  defp extract_text(item, tag) do
    case Floki.find(item, tag) do
      [{_, _, children}] ->
        case children do
          [text] when is_binary(text) ->
            text

          list when is_list(list) ->
            list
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

      _ ->
        nil
    end
  end

  defp extract_link(item) do
    case Floki.find(item, "link") do
      [{_, [{_, href} | _], _}] -> href
      [{_, _, [href]}] when is_binary(href) -> href
      _ -> nil
    end
  end
end
