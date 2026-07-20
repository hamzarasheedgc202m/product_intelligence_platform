defmodule Pip.Acquisition.Connectors.CSVFeedConnector do
  @moduledoc "Connector for CSV product feeds and file-based imports."
  use Pip.Acquisition.Connector

  @impl true
  def init(config) do
    state = %{
      url: config["url"] || config[:url],
      file_path: config["file_path"] || config[:file_path],
      delimiter: config["delimiter"] || ",",
      has_header: Map.get(config, :has_header, true),
      encoding: config["encoding"] || "utf-8"
    }

    {:ok, state}
  end

  @impl true
  def fetch(%{file_path: path} = state) when is_binary(path) do
    case File.read(path) do
      {:ok, content} ->
        items = parse_csv(content, state)
        {:ok, items}

      {:error, reason} ->
        {:error, "CSV file read error: #{reason}"}
    end
  end

  def fetch(%{url: url} = state) when is_binary(url) do
    case Req.get(url, receive_timeout: 30_000) do
      {:ok, %{status: 200, body: body}} when is_binary(body) ->
        items = parse_csv(body, state)
        {:ok, items}

      {:ok, %{status: status}} ->
        {:error, "CSV feed returned #{status}"}

      {:error, exception} ->
        {:error, "CSV feed request failed: #{Exception.message(exception)}"}
    end
  end

  def fetch(_), do: {:error, "No URL or file_path configured"}

  @impl true
  def health(%{url: url}) when is_binary(url) do
    case Req.get(url, receive_timeout: 5000) do
      {:ok, %{status: status}} when status in 200..299 -> :ok
      _ -> {:error, "CSV feed unreachable"}
    end
  end

  def health(%{file_path: path}) when is_binary(path) do
    if File.exists?(path), do: :ok, else: {:error, "CSV file not found"}
  end

  def health(_), do: {:error, "No source configured"}

  defp parse_csv(content, %{delimiter: delimiter, has_header: true}) do
    content
    |> String.split("\n")
    |> Enum.reject(&(&1 == ""))
    |> then(fn
      [header | rows] ->
        headers = header |> String.split(delimiter) |> Enum.map(&String.trim/1)

        Enum.map(rows, fn row ->
          values = row |> String.split(delimiter) |> Enum.map(&String.trim/1)
          Enum.zip(headers, values) |> Map.new()
        end)

      [] ->
        []
    end)
  end

  defp parse_csv(content, %{delimiter: delimiter}) do
    content
    |> String.split("\n")
    |> Enum.reject(&(&1 == ""))
    |> Enum.with_index()
    |> Enum.map(fn {row, idx} ->
      values = row |> String.split(delimiter) |> Enum.map(&String.trim/1)
      %{"_row" => idx, "_data" => values}
    end)
  end
end
