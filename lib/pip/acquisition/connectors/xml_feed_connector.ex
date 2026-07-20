defmodule Pip.Acquisition.Connectors.XMLFeedConnector do
  @moduledoc "Connector for XML/RSS product feeds."
  use Pip.Acquisition.Connector

  @impl true
  def init(config) do
    state = %{
      url: config["url"] || config[:url],
      auth: config["auth"] || %{},
      timeout: config["timeout"] || 30_000,
      item_path: config["item_path"] || "/rss/channel/item"
    }

    {:ok, state}
  end

  @impl true
  def fetch(%{url: url} = state) do
    case Req.get(url, receive_timeout: state.timeout) do
      {:ok, %{status: 200, body: body}} when is_binary(body) ->
        items = parse_xml(body, state)
        {:ok, items}

      {:ok, %{status: status}} ->
        {:error, "XML feed returned #{status}"}

      {:error, exception} ->
        {:error, "XML feed request failed: #{Exception.message(exception)}"}
    end
  end

  @impl true
  def health(%{url: url}) do
    case Req.get(url, receive_timeout: 5000) do
      {:ok, %{status: status}} when status in 200..299 -> :ok
      _ -> {:error, "XML feed unreachable"}
    end
  end

  defp parse_xml(body, _state) do
    case Floki.parse_document(body) do
      {:ok, document} ->
        document
        |> Floki.find("item")
        |> Enum.map(&parse_item/1)

      _ ->
        []
    end
  end

  defp parse_item(item) do
    %{
      "title" => extract_text(item, "title"),
      "description" => extract_text(item, "description"),
      "link" => extract_attr(item, "a", "href"),
      "price" => extract_text(item, "price"),
      "sku" => extract_text(item, "sku"),
      "image" => extract_attr(item, "image", "url"),
      "category" => extract_text(item, "category"),
      "brand" => extract_text(item, "brand")
    }
  end

  defp extract_text(item, tag) do
    case Floki.find(item, tag) do
      [{_, _, [text]}] -> text
      [{_, _, text}] when is_list(text) -> List.to_string(text)
      _ -> nil
    end
  end

  defp extract_attr(item, tag, attr) do
    case Floki.find(item, tag) do
      [{_, [{^attr, value} | _], _}] -> value
      _ -> nil
    end
  end
end
