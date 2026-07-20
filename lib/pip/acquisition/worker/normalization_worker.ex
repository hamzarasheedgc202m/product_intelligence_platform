defmodule Pip.Acquisition.Worker.NormalizationWorker do
  @moduledoc "Oban worker that normalizes raw acquisition data into the universal schema."
  use Oban.Worker, queue: :acquisition, max_attempts: 3

  alias Pip.Normalization
  alias Pip.Acquisition

  @impl Oban.Worker
  def perform(%Oban.Job{
        args: %{"raw_data" => raw_data, "connector_type" => connector_type} = args
      }) do
    opts = %{
      connector_id: args["connector_id"],
      research_job_id: args["research_job_id"],
      source_product_id: args["source_product_id"]
    }

    case Normalization.normalize_and_save(raw_data, connector_type, opts) do
      {:ok, normalized} ->
        Pip.Acquisition.Worker.ValidationWorker.enqueue(normalized.id)
        :ok

      {:error, changeset} ->
        errors = Ecto.Changeset.traverse_errors(changeset, fn {msg, _} -> msg end)
        {:error, "Normalization failed: #{inspect(errors)}"}
    end
  rescue
    e ->
      Acquisition.log_error("normalization", "worker_error", Exception.message(e))
      {:error, Exception.message(e)}
  end

  def enqueue_batch(raw_records, connector_type, opts \\ []) do
    raw_records
    |> Enum.with_index()
    |> Enum.map(fn {raw, _idx} ->
      args =
        Map.merge(
          %{
            "raw_data" => raw,
            "connector_type" => connector_type
          },
          Map.new(opts)
        )

      new(args, priority: 50, queue: :acquisition)
    end)
    |> Oban.insert_all()
  end
end
