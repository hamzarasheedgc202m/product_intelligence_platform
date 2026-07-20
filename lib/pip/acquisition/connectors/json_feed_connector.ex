defmodule Pip.Acquisition.Connectors.JSONFeedConnector do
  @moduledoc "Connector for JSON API feeds and product listings."
  use Pip.Acquisition.Connector

  @impl true
  def init(config) do
    state = %{
      url: config["url"] || config[:url],
      auth: config["auth"] || %{},
      timeout: config["timeout"] || 30_000,
      items_key: config["items_key"] || "items",
      headers: config["headers"] || []
    }

    {:ok, state}
  end

  @impl true
  def fetch(%{url: url} = state) do
    case Req.get(url, headers: state.headers, receive_timeout: state.timeout) do
      {:ok, %{status: 200, body: body}} ->
        items = extract_items(body, state)
        {:ok, items}

      {:ok, %{status: status}} ->
        {:error, "JSON feed returned #{status}"}

      {:error, exception} ->
        {:error, "JSON feed request failed: #{Exception.message(exception)}"}
    end
  end

  @impl true
  def health(%{url: url}) do
    case Req.get(url, receive_timeout: 5000) do
      {:ok, %{status: status}} when status in 200..299 -> :ok
      _ -> {:error, "JSON feed unreachable"}
    end
  end

  defp extract_items(body, %{items_key: key}) when is_map(body) do
    case Map.get(body, key) do
      items when is_list(items) -> items
      _ -> body["data"] || body["results"] || [body]
    end
  end

  defp extract_items(body, _) when is_list(body), do: body
  defp extract_items(_, _), do: []
end
