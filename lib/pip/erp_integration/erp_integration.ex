defmodule Pip.ERPIntegration do
  @moduledoc """
  The ERPIntegration context.

  Manages one-way synchronization of approved products to ERPNext.

  ## Design Decisions
  - ONE WAY ONLY: PIP → ERPNext. Never ERPNext → PIP.
  - Only APPROVED products can be synced.
  - Sync is triggered manually by erp_operator role, or via Oban cron.
  - Each sync attempt is logged in erp_sync_jobs for full audit trail.
  - ERP item code is stored back on the Product after successful sync.

  ## Sync Flow
  1. Product approved in PIP
  2. erp_operator triggers sync (or Oban cron triggers it)
  3. ERPSyncWorker maps PIP product → ERPNext Item payload
  4. POST to ERPNext /api/resource/Item
  5. On success: store erp_item_code on product, mark sync_job as done
  6. On failure: retry 3x with backoff, alert admin on final failure
  """

  import Ecto.Query, warn: false

  alias Pip.Repo
  alias Pip.ERPIntegration.{ERPSyncJob, ERPProductMapping}
  alias Pip.ERPIntegration.Workers.ERPSyncWorker

  # ── Sync Jobs ─────────────────────────────────────────────────────────────

  @doc "Enqueues an ERPNext sync job for an approved product."
  def enqueue_sync(product_id, triggered_by_user_id) do
    product = Pip.Catalog.get_product!(product_id)

    unless product.status == :approved do
      {:error, :product_not_approved}
    else
      {:ok, sync_job} =
        %ERPSyncJob{}
        |> ERPSyncJob.changeset(%{
          product_id: product_id,
          triggered_by: triggered_by_user_id,
          status: :pending
        })
        |> Repo.insert()

      ERPSyncWorker.new(%{sync_job_id: sync_job.id, product_id: product_id})
      |> Oban.insert()
    end
  end

  @doc "Returns all sync jobs, optionally filtered."
  def list_sync_jobs(params \\ %{}) do
    from(j in ERPSyncJob,
      order_by: [desc: j.inserted_at],
      preload: [:product, :triggered_by_user]
    )
    |> apply_sync_filters(params)
    |> Repo.all()
  end

  @doc "Returns sync jobs for a specific product."
  def list_sync_jobs_for_product(product_id) do
    from(j in ERPSyncJob,
      where: j.product_id == ^product_id,
      order_by: [desc: j.inserted_at]
    )
    |> Repo.all()
  end

  @doc "Updates a sync job status."
  def update_sync_job(%ERPSyncJob{} = job, attrs) do
    job
    |> ERPSyncJob.changeset(attrs)
    |> Repo.update()
  end

  @doc "Gets a sync job by ID."
  def get_sync_job!(id), do: Repo.get!(ERPSyncJob, id)

  # ── Product Mappings ───────────────────────────────────────────────────────

  @doc "Gets the ERPNext item code for a product (if synced)."
  def get_erp_mapping(product_id) do
    Repo.get_by(ERPProductMapping, product_id: product_id)
  end

  @doc "Creates or updates the ERP product mapping after successful sync."
  def upsert_erp_mapping(product_id, erp_item_code, synced_at) do
    %ERPProductMapping{}
    |> ERPProductMapping.changeset(%{
      product_id: product_id,
      erp_item_code: erp_item_code,
      last_synced_at: synced_at
    })
    |> Repo.insert(
      on_conflict: {:replace, [:erp_item_code, :last_synced_at]},
      conflict_target: :product_id
    )
  end

  # ── Private ────────────────────────────────────────────────────────────────

  defp apply_sync_filters(query, params) do
    Enum.reduce(params, query, fn
      {"status", status}, q when is_binary(status) and status != "" ->
        from j in q, where: j.status == ^String.to_existing_atom(status)

      _other, q ->
        q
    end)
  end
end
