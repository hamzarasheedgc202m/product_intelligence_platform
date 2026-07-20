defmodule Pip.Acquisition.ConnectorManager do
  @moduledoc """
  Manages connector lifecycle: registration, health monitoring,
  credential rotation, automatic retry, and pause/resume.
  """

  use GenServer

  alias Pip.Acquisition

  # ── Client API ─────────────────────────────────────────────────────────

  def start_link(_opts) do
    GenServer.start_link(__MODULE__, %{}, name: __MODULE__)
  end

  def register_connector(id, module, config) do
    GenServer.call(__MODULE__, {:register, id, module, config})
  end

  def unregister_connector(id) do
    GenServer.call(__MODULE__, {:unregister, id})
  end

  def list_connectors do
    GenServer.call(__MODULE__, :list)
  end

  def get_connector_state(id) do
    GenServer.call(__MODULE__, {:get, id})
  end

  def fetch_data(connector_id) do
    GenServer.call(__MODULE__, {:fetch, connector_id}, 60_000)
  end

  def check_health(connector_id) do
    GenServer.call(__MODULE__, {:health_check, connector_id}, 30_000)
  end

  def pause_connector(id) do
    GenServer.call(__MODULE__, {:set_status, id, :paused})
  end

  def resume_connector(id) do
    GenServer.call(__MODULE__, {:set_status, id, :active})
  end

  def rotate_credentials(id, new_config) do
    GenServer.call(__MODULE__, {:rotate_credentials, id, new_config})
  end

  # ── Server Callbacks ──────────────────────────────────────────────────

  @impl true
  def init(_state) do
    # Load active connectors from DB on startup; gracefully handle if tables don't exist yet
    state =
      try do
        connectors = Acquisition.list_connectors(health: "healthy")

        Map.new(connectors, fn c ->
          {c.id,
           %{
             id: c.id,
             module: resolve_module(c.connector_type),
             config: c.config,
             state: nil,
             health: c.health || "unknown",
             status: :active
           }}
        end)
      rescue
        _ -> %{}
      catch
        :exit, _ -> %{}
      end

    {:ok, state, {:continue, :init_states}}
  end

  @impl true
  def handle_continue(:init_states, state) do
    new_state =
      Enum.reduce(state, state, fn {id, entry}, acc ->
        case entry.module.init(entry.config) do
          {:ok, conn_state} -> Map.put(acc, id, %{entry | state: conn_state})
          _ -> acc
        end
      end)

    {:noreply, new_state}
  end

  @impl true
  def handle_call({:register, id, module, config}, _from, state) do
    case module.init(config) do
      {:ok, conn_state} ->
        entry = %{
          id: id,
          module: module,
          config: config,
          state: conn_state,
          health: :unknown,
          status: :active
        }

        {:reply, :ok, Map.put(state, id, entry)}

      {:error, reason} ->
        {:reply, {:error, reason}, state}
    end
  end

  def handle_call({:unregister, id}, _from, state) do
    {:reply, :ok, Map.delete(state, id)}
  end

  def handle_call(:list, _from, state) do
    {:reply, Map.values(state), state}
  end

  def handle_call({:get, id}, _from, state) do
    {:reply, Map.get(state, id), state}
  end

  def handle_call({:fetch, connector_id}, _from, state) do
    case Map.get(state, connector_id) do
      nil ->
        {:reply, {:error, :not_found}, state}

      %{status: :paused} ->
        {:reply, {:error, :paused}, state}

      %{module: module, state: conn_state} = entry ->
        case module.fetch(conn_state) do
          {:ok, items} ->
            updated = %{entry | health: "healthy"}
            Acquisition.update_connector_health(connector_id, "healthy")
            {:reply, {:ok, items}, Map.put(state, connector_id, updated)}

          {:error, reason} ->
            updated = %{entry | health: "unhealthy"}
            Acquisition.update_connector_health(connector_id, "unhealthy")

            Acquisition.log_error(
              "connector",
              "fetch_failed",
              "Connector #{connector_id} failed: #{inspect(reason)}",
              source_id: connector_id
            )

            {:reply, {:error, reason}, Map.put(state, connector_id, updated)}
        end
    end
  end

  def handle_call({:health_check, connector_id}, _from, state) do
    case Map.get(state, connector_id) do
      nil ->
        {:reply, {:error, :not_found}, state}

      %{module: module, state: conn_state} = entry ->
        start_time = System.monotonic_time(:millisecond)

        health_result = module.health(conn_state)
        _duration = System.monotonic_time(:millisecond) - start_time

        status =
          case health_result do
            :ok -> "healthy"
            {:error, _} -> "unhealthy"
          end

        Acquisition.log_health_check(connector_id, status, check_type: "scheduled_health_check")

        updated = %{entry | health: status}
        {:reply, health_result, Map.put(state, connector_id, updated)}
    end
  end

  def handle_call({:set_status, id, new_status}, _from, state) do
    case Map.get(state, id) do
      nil ->
        {:reply, {:error, :not_found}, state}

      entry ->
        updated = %{entry | status: new_status}
        {:reply, :ok, Map.put(state, id, updated)}
    end
  end

  def handle_call({:rotate_credentials, id, new_config}, _from, state) do
    case Map.get(state, id) do
      nil ->
        {:reply, {:error, :not_found}, state}

      %{module: module} = entry ->
        case module.init(new_config) do
          {:ok, conn_state} ->
            updated = %{entry | config: new_config, state: conn_state, health: :unknown}
            {:reply, :ok, Map.put(state, id, updated)}

          {:error, reason} ->
            {:reply, {:error, reason}, state}
        end
    end
  end

  # ── Private ────────────────────────────────────────────────────────────

  defp resolve_module(type) do
    case type do
      "api" -> Pip.Acquisition.Connectors.OfficialAPIConnector
      "xml_feed" -> Pip.Acquisition.Connectors.XMLFeedConnector
      "json_feed" -> Pip.Acquisition.Connectors.JSONFeedConnector
      "csv_feed" -> Pip.Acquisition.Connectors.CSVFeedConnector
      "excel" -> Pip.Acquisition.Connectors.ExcelConnector
      "rss_feed" -> Pip.Acquisition.Connectors.RSSFeedConnector
      "partner" -> Pip.Acquisition.Connectors.PartnerConnector
      "crawler" -> Pip.Acquisition.Connectors.PublicCrawlerConnector
      "manual" -> Pip.Acquisition.Connectors.ManualResearchConnector
      _ -> Pip.Acquisition.Connectors.JSONFeedConnector
    end
  end
end
