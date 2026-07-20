defmodule Pip.Acquisition do
  @moduledoc """
  Data Acquisition & Integration Engine.

  Manages connectors, research jobs, acquisition jobs, health monitoring,
  error logging, and orchestrates the full data acquisition pipeline.

  ## Pipeline
  Research Request → Research Job → Connector Manager → Data Acquisition →
  Validation → Normalization → AI Verification → Product Intelligence DB
  """

  import Ecto.Query
  alias Pip.Repo

  alias Pip.Acquisition.Schemas.{
    Connector,
    APIProvider,
    Product,
    ProductSource,
    ResearchJob,
    AcquisitionJob,
    ConnectorHealthLog,
    ErrorLog
  }

  # ── Connectors ─────────────────────────────────────────────────────────

  def list_connectors(opts \\ []) do
    Connector
    |> order_by([c], asc: c.priority, asc: c.name)
    |> filter_connectors(opts)
    |> Repo.all()
  end

  def get_connector!(id), do: Repo.get!(Connector, id)

  def get_connector(id), do: Repo.get(Connector, id)

  def create_connector(attrs) do
    %Connector{}
    |> Connector.changeset(attrs)
    |> Repo.insert()
  end

  def update_connector(%Connector{} = connector, attrs) do
    connector
    |> Connector.changeset(attrs)
    |> Repo.update()
  end

  def delete_connector(%Connector{} = connector) do
    Repo.delete(connector)
  end

  def change_connector(%Connector{} = connector, attrs \\ %{}) do
    Connector.changeset(connector, attrs)
  end

  def healthy_connectors do
    Connector
    |> where([c], c.health == "healthy" or c.health == "unknown")
    |> order_by([c], asc: c.priority)
    |> Repo.all()
  end

  def unhealthy_connectors do
    Connector
    |> where([c], c.health in ["unhealthy", "degraded"])
    |> Repo.all()
  end

  defp filter_connectors(query, []), do: query

  defp filter_connectors(query, [{:type, type} | rest]) when is_binary(type) do
    query |> where([c], c.connector_type == ^type) |> filter_connectors(rest)
  end

  defp filter_connectors(query, [{:health, health} | rest]) when is_binary(health) do
    query |> where([c], c.health == ^health) |> filter_connectors(rest)
  end

  defp filter_connectors(query, [_ | rest]), do: filter_connectors(query, rest)

  # ── API Providers ──────────────────────────────────────────────────────

  def list_api_providers(opts \\ []) do
    APIProvider
    |> filter_api_providers(opts)
    |> Repo.all()
  end

  def get_api_provider!(id), do: Repo.get!(APIProvider, id)

  def create_api_provider(attrs) do
    %APIProvider{}
    |> APIProvider.changeset(attrs)
    |> Repo.insert()
  end

  def update_api_provider(%APIProvider{} = provider, attrs) do
    provider
    |> APIProvider.changeset(attrs)
    |> Repo.update()
  end

  def delete_api_provider(%APIProvider{} = provider) do
    Repo.delete(provider)
  end

  def change_api_provider(%APIProvider{} = provider, attrs \\ %{}) do
    APIProvider.changeset(provider, attrs)
  end

  defp filter_api_providers(query, []), do: query

  defp filter_api_providers(query, [{:status, status} | rest]) do
    query |> where([p], p.status == ^status) |> filter_api_providers(rest)
  end

  defp filter_api_providers(query, [_ | rest]), do: filter_api_providers(query, rest)

  # ── Products (Acquisition) ─────────────────────────────────────────────

  def list_acquisition_products(opts \\ []) do
    Product
    |> filter_acquisition_products(opts)
    |> Repo.all()
  end

  def get_product!(id), do: Repo.get!(Product, id)

  def create_product(attrs) do
    %Product{}
    |> Product.changeset(attrs)
    |> Repo.insert()
  end

  defp filter_acquisition_products(query, []), do: query

  defp filter_acquisition_products(query, [{:category, cat} | rest]) do
    query |> where([p], p.category == ^cat) |> filter_acquisition_products(rest)
  end

  defp filter_acquisition_products(query, [{:brand, brand} | rest]) do
    query |> where([p], p.brand == ^brand) |> filter_acquisition_products(rest)
  end

  defp filter_acquisition_products(query, [_ | rest]),
    do: filter_acquisition_products(query, rest)

  # ── Product Sources ────────────────────────────────────────────────────

  def list_product_sources(product_id) do
    ProductSource
    |> where([ps], ps.product_id == ^product_id)
    |> Repo.all()
  end

  def create_product_source(attrs) do
    %ProductSource{}
    |> ProductSource.changeset(attrs)
    |> Repo.insert()
  end

  # ── Research Jobs ──────────────────────────────────────────────────────

  def list_research_jobs(opts \\ []) do
    ResearchJob
    |> order_by([j], desc: j.inserted_at)
    |> filter_research_jobs(opts)
    |> Repo.all()
  end

  def get_research_job!(id), do: Repo.get!(ResearchJob, id)

  def create_research_job(attrs) do
    %ResearchJob{}
    |> ResearchJob.changeset(attrs)
    |> Repo.insert()
  end

  def update_research_job(%ResearchJob{} = job, attrs) do
    job
    |> ResearchJob.changeset(attrs)
    |> Repo.update()
  end

  def start_research_job(%ResearchJob{} = job) do
    job
    |> ResearchJob.changeset(%{status: :running, started_at: DateTime.utc_now()})
    |> Repo.update()
  end

  def complete_research_job(%ResearchJob{} = job, result) do
    job
    |> ResearchJob.changeset(%{
      status: :completed,
      completed_at: DateTime.utc_now(),
      progress: 100.0,
      result: result
    })
    |> Repo.update()
  end

  def fail_research_job(%ResearchJob{} = job, error) do
    job
    |> ResearchJob.changeset(%{
      status: :failed,
      error: error,
      completed_at: DateTime.utc_now()
    })
    |> Repo.update()
  end

  def update_job_progress(%ResearchJob{} = job, processed, failed, total) do
    progress = if total > 0, do: processed / total * 100, else: 0

    job
    |> ResearchJob.changeset(%{
      processed_items: processed,
      failed_items: failed,
      total_items: total,
      progress: min(progress, 100.0)
    })
    |> Repo.update()
  end

  defp filter_research_jobs(query, []), do: query

  defp filter_research_jobs(query, [{:status, status} | rest]) do
    query |> where([j], j.status == ^status) |> filter_research_jobs(rest)
  end

  defp filter_research_jobs(query, [{:job_type, type} | rest]) do
    query |> where([j], j.job_type == ^type) |> filter_research_jobs(rest)
  end

  defp filter_research_jobs(query, [_ | rest]), do: filter_research_jobs(query, rest)

  # ── Acquisition Jobs ───────────────────────────────────────────────────

  def list_acquisition_jobs(connector_id) do
    AcquisitionJob
    |> where([j], j.connector_id == ^connector_id)
    |> order_by([j], desc: j.inserted_at)
    |> Repo.all()
  end

  def create_acquisition_job(attrs) do
    %AcquisitionJob{}
    |> AcquisitionJob.changeset(attrs)
    |> Repo.insert()
  end

  def update_acquisition_job(%AcquisitionJob{} = job, attrs) do
    job
    |> AcquisitionJob.changeset(attrs)
    |> Repo.update()
  end

  # ── Connector Health ───────────────────────────────────────────────────

  def log_health_check(connector_id, status, opts \\ []) do
    %ConnectorHealthLog{}
    |> ConnectorHealthLog.changeset(%{
      connector_id: connector_id,
      status: status,
      response_time_ms: opts[:response_time_ms],
      error_message: opts[:error_message],
      check_type: opts[:check_type] || "health_check",
      metadata: opts[:metadata] || %{},
      checked_at: DateTime.utc_now()
    })
    |> Repo.insert()
  end

  def update_connector_health(connector_id, health_status) do
    get_connector(connector_id)
    |> case do
      nil ->
        {:error, :not_found}

      connector ->
        connector
        |> Connector.changeset(%{health: health_status, last_sync_at: DateTime.utc_now()})
        |> Repo.update()
    end
  end

  def recent_health_logs(connector_id, limit \\ 10) do
    ConnectorHealthLog
    |> where([h], h.connector_id == ^connector_id)
    |> order_by([h], desc: h.checked_at)
    |> limit(^limit)
    |> Repo.all()
  end

  # ── Error Logging ──────────────────────────────────────────────────────

  def log_error(source, error_type, message, opts \\ []) do
    %ErrorLog{}
    |> ErrorLog.changeset(%{
      source: source,
      source_id: opts[:source_id],
      error_type: error_type,
      error_message: message,
      stacktrace: opts[:stacktrace],
      context: opts[:context] || %{},
      severity: opts[:severity] || "error"
    })
    |> Repo.insert()
  end

  def list_error_logs(opts \\ []) do
    ErrorLog
    |> order_by([e], desc: e.inserted_at)
    |> filter_error_logs(opts)
    |> Repo.all()
  end

  def resolve_error(%ErrorLog{} = error, user_id) do
    error
    |> ErrorLog.changeset(%{
      resolved: true,
      resolved_at: DateTime.utc_now(),
      resolved_by_user_id: user_id
    })
    |> Repo.update()
  end

  def unresolved_error_count do
    ErrorLog |> where([e], e.resolved == false) |> Repo.aggregate(:count)
  end

  defp filter_error_logs(query, []), do: query

  defp filter_error_logs(query, [{:source, source} | rest]) do
    query |> where([e], e.source == ^source) |> filter_error_logs(rest)
  end

  defp filter_error_logs(query, [{:severity, severity} | rest]) do
    query |> where([e], e.severity == ^severity) |> filter_error_logs(rest)
  end

  defp filter_error_logs(query, [{:unresolved, true} | rest]) do
    query |> where([e], e.resolved == false) |> filter_error_logs(rest)
  end

  defp filter_error_logs(query, [_ | rest]), do: filter_error_logs(query, rest)

  # ── Dashboard Stats ────────────────────────────────────────────────────

  def acquisition_stats do
    %{
      total_connectors: Repo.aggregate(Connector, :count),
      healthy_connectors:
        Repo.aggregate(from(c in Connector, where: c.health in ["healthy", "unknown"]), :count),
      unhealthy_connectors:
        Repo.aggregate(from(c in Connector, where: c.health in ["unhealthy", "degraded"]), :count),
      total_products: Repo.aggregate(Product, :count),
      total_sources: Repo.aggregate(ProductSource, :count),
      total_api_providers: Repo.aggregate(APIProvider, :count),
      active_api_providers:
        Repo.aggregate(from(p in APIProvider, where: p.status == "active"), :count),
      running_jobs: Repo.aggregate(from(j in ResearchJob, where: j.status == :running), :count),
      completed_jobs:
        Repo.aggregate(from(j in ResearchJob, where: j.status == :completed), :count),
      failed_jobs: Repo.aggregate(from(j in ResearchJob, where: j.status == :failed), :count),
      unresolved_errors: unresolved_error_count()
    }
  end
end
