defmodule Pip.Acquisition.Worker.ManualUploadWorker do
  @moduledoc "Oban worker that processes manual research uploads."
  use Oban.Worker, queue: :acquisition, max_attempts: 3

  alias Pip.ManualResearch
  alias Pip.Normalization
  alias Pip.Acquisition

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"upload_id" => upload_id}}) do
    upload = ManualResearch.get_upload!(upload_id)

    case ManualResearch.process_upload(upload) do
      {:ok, processed} ->
        case processed.extracted_data do
          %{"_data" => rows} when is_list(rows) ->
            Enum.each(rows, fn row ->
              Normalization.normalize_and_save(row, "manual",
                connector_id: nil,
                research_job_id: upload.research_job_id
              )
            end)

            :ok

          %{rows: rows} when is_list(rows) ->
            Enum.each(rows, fn row ->
              Normalization.normalize_and_save(row, "manual",
                connector_id: nil,
                research_job_id: upload.research_job_id
              )
            end)

            :ok

          _ ->
            Acquisition.log_error(
              "manual_upload",
              "no_data_extracted",
              "Upload #{upload_id} produced no extractable data",
              source_id: upload_id,
              severity: "warning"
            )

            :ok
        end

      {:error, reason} ->
        {:error, "Upload processing failed: #{inspect(reason)}"}
    end
  rescue
    e ->
      Acquisition.log_error("manual_upload", "worker_error", Exception.message(e),
        source_id: upload_id
      )

      {:error, Exception.message(e)}
  end
end
