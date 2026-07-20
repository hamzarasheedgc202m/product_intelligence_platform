defmodule Pip.Acquisition.Worker.ScheduledSyncWorker do
  @moduledoc "Oban scheduled worker that runs periodic sync for all active connectors."
  use Oban.Worker, queue: :acquisition, max_attempts: 2

  alias Pip.Acquisition

  @impl Oban.Worker
  def perform(%Oban.Job{args: args}) do
    connector_ids = args["connector_ids"] || []

    connectors =
      if connector_ids != [] do
        Enum.map(connector_ids, &Acquisition.get_connector/1) |> Enum.reject(&is_nil/1)
      else
        Acquisition.healthy_connectors()
      end

    results =
      connectors
      |> Enum.map(fn connector ->
        case Pip.Acquisition.Worker.AcquisitionWorker.new(%{"connector_id" => connector.id})
             |> Oban.insert() do
          {:ok, _} -> {connector.id, :queued}
          {:error, _} -> {connector.id, :failed}
        end
      end)

    %{
      scheduled: length(connectors),
      queued: Enum.count(results, fn {_, s} -> s == :queued end),
      failed: Enum.count(results, fn {_, s} -> s == :failed end)
    }
    |> then(fn stats ->
      if stats.failed > 0 do
        Acquisition.log_error(
          "scheduler",
          "sync_partial_failure",
          "#{stats.failed} of #{stats.scheduled} connectors failed to queue",
          context: stats
        )
      end
    end)

    :ok
  end

  @doc "Schedule a nightly sync job."
  def schedule_nightly do
    %{}
    |> new(scheduled_at: next_nightly_time(), queue: :acquisition)
    |> Oban.insert()
  end

  @doc "Schedule immediate sync for specific connectors."
  def sync_now(connector_ids) do
    %{"connector_ids" => connector_ids}
    |> new(priority: 10)
    |> Oban.insert()
  end

  defp next_nightly_time do
    now = Date.utc_today()
    tomorrow = Date.add(now, 1)
    DateTime.new!(tomorrow, ~T[02:00:00])
  end
end
