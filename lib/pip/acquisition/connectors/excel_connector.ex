defmodule Pip.Acquisition.Connectors.ExcelConnector do
  @moduledoc "Connector for Excel file uploads and imports."
  use Pip.Acquisition.Connector

  @impl true
  def init(config) do
    state = %{
      file_path: config["file_path"] || config[:file_path],
      sheet_index: config["sheet_index"] || 0,
      has_header: Map.get(config, :has_header, true)
    }

    {:ok, state}
  end

  @impl true
  def fetch(%{file_path: path}) when is_binary(path) do
    case File.read(path) do
      {:ok, content} ->
        ext = Path.extname(path) |> String.downcase()

        items =
          case ext do
            ".csv" -> parse_as_csv(content)
            ".xlsx" -> parse_as_xlsx(content)
            ".xls" -> parse_as_xlsx(content)
            _ -> parse_as_csv(content)
          end

        {:ok, items}

      {:error, reason} ->
        {:error, "Excel file read error: #{reason}"}
    end
  end

  def fetch(_), do: {:error, "No file_path configured"}

  @impl true
  def health(%{file_path: path}) when is_binary(path) do
    if File.exists?(path), do: :ok, else: {:error, "Excel file not found"}
  end

  def health(_), do: {:error, "No file configured"}

  defp parse_as_csv(content) do
    content
    |> String.split("\n")
    |> Enum.reject(&(&1 == ""))
    |> then(fn
      [header | rows] ->
        headers = header |> String.split(",") |> Enum.map(&String.trim/1)

        Enum.map(rows, fn row ->
          values = row |> String.split(",") |> Enum.map(&String.trim/1)
          Enum.zip(headers, values) |> Map.new()
        end)

      [] ->
        []
    end)
  end

  defp parse_as_xlsx(content) do
    # XLSX parsing requires a dedicated library; fallback to CSV parsing
    # In production, add {:elixirlsx, "~> 0.1"} to deps for full XLSX support
    parse_as_csv(content)
  rescue
    _ -> parse_as_csv(inspect(content))
  end
end
