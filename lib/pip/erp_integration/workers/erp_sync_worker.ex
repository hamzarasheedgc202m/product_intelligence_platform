defmodule Pip.ERPIntegration.Workers.ERPSyncWorker do
  @moduledoc """
  Oban worker for ERPNext product synchronization.

  Processes jobs from the `:erp_sync` queue.
  Retries up to 3 times with exponential backoff.

  ## Job Schema
  ```json
  {
    "sync_job_id": "uuid",
    "product_id": "uuid",
    "health_check": false  // optional: true for cron health checks
  }
  ```
  """

  use Oban.Worker,
    queue: :erp_sync,
    max_attempts: 3,
    unique: [period: 300, fields: [:args]]

  require Logger

  alias Pip.ERPIntegration
  alias Pip.ERPIntegration.Client.ERPNextClient
  alias Pip.ERPIntegration.Mappers.ItemMapper

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"health_check" => true}}) do
    case ERPNextClient.health_check() do
      :ok ->
        Logger.info("ERPNext health check: OK")
        :ok

      {:error, reason} ->
        Logger.warning("ERPNext health check failed", reason: reason)
        # Don't retry health checks on failure
        :ok
    end
  end

  def perform(%Oban.Job{args: %{"sync_job_id" => sync_job_id, "product_id" => product_id}}) do
    Logger.info("ERPNext sync started", product_id: product_id, sync_job_id: sync_job_id)

    sync_job = ERPIntegration.get_sync_job!(sync_job_id)
    product = Pip.Catalog.get_product!(product_id) |> Pip.Repo.preload([:category, :variants])

    # Mark as running
    ERPIntegration.update_sync_job(sync_job, %{status: :running, started_at: DateTime.utc_now()})

    payload = ItemMapper.to_erpnext_item(product)

    case ERPNextClient.create_item(payload) do
      {:ok, response} ->
        erp_item_code = get_in(response, ["data", "name"]) || product.sku
        now = DateTime.utc_now()

        ERPIntegration.update_sync_job(sync_job, %{
          status: :completed,
          erp_item_code: erp_item_code,
          payload_sent: payload,
          response_received: response,
          completed_at: now
        })

        ERPIntegration.upsert_erp_mapping(product_id, erp_item_code, now)

        Pip.Catalog.transition_status(product, :erp_synced)

        Logger.info("ERPNext sync completed",
          product_id: product_id,
          erp_item_code: erp_item_code
        )

        :ok

      {:error, reason} ->
        ERPIntegration.update_sync_job(sync_job, %{
          status: :failed,
          error_message: inspect(reason),
          completed_at: DateTime.utc_now()
        })

        Logger.error("ERPNext sync failed", product_id: product_id, reason: inspect(reason))

        {:error, reason}
    end
  end
end
