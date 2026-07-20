defmodule Pip.Acquisition.Connectors.ManualResearchConnector do
  @moduledoc "Connector for manual research data entry and processing."
  use Pip.Acquisition.Connector

  @impl true
  def init(config) do
    state = %{
      research_job_id: config["research_job_id"] || config[:research_job_id],
      user_id: config["user_id"] || config[:user_id],
      upload_dir: config["upload_dir"] || "/tmp/pip/uploads"
    }

    {:ok, state}
  end

  @impl true
  def fetch(%{research_job_id: job_id}) when not is_nil(job_id) do
    uploads =
      Pip.ManualResearch.list_uploads(research_job_id: job_id, status: :completed)
      |> Enum.flat_map(fn upload ->
        upload.extracted_data["_data"] || upload.extracted_data["rows"] || []
      end)

    {:ok, uploads}
  end

  def fetch(%{upload_dir: dir}) do
    case File.ls(dir) do
      {:ok, files} ->
        items =
          files
          |> Enum.filter(&String.ends_with?(&1, [".csv", ".json", ".xlsx"]))
          |> Enum.flat_map(&process_file/1)

        {:ok, items}

      {:error, reason} ->
        {:error, "Upload directory error: #{reason}"}
    end
  end

  def fetch(_), do: {:ok, []}

  @impl true
  def health(%{upload_dir: dir}) do
    if File.dir?(dir), do: :ok, else: {:error, "Upload directory not found"}
  end

  defp process_file(filename) do
    path = Path.join("/tmp/pip/uploads", filename)

    case Path.extname(filename) do
      ".csv" -> parse_csv_file(path)
      ".json" -> parse_json_file(path)
      _ -> []
    end
  end

  defp parse_csv_file(path) do
    case File.read(path) do
      {:ok, content} ->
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

      _ ->
        []
    end
  end

  defp parse_json_file(path) do
    case File.read(path) do
      {:ok, content} ->
        case Jason.decode(content) do
          {:ok, items} when is_list(items) -> items
          {:ok, %{"products" => items}} when is_list(items) -> items
          _ -> []
        end

      _ ->
        []
    end
  end
end
