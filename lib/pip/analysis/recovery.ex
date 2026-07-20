defmodule Pip.Analysis.Recovery do
  @moduledoc """
  OTP GenServer that monitors for stale/stuck analyses and recovers them.

  Runs on application startup to recover any analyses that were left in
  'running' state due to crashes or restarts. Also periodically checks
  for stuck analyses during runtime.

  Self-healing: if the application crashes, this process will find and
  finalize any analyses that were left in an incomplete state.
  """

  use GenServer
  require Logger

  alias Pip.Analysis.AnalysisOrchestrator

  @check_interval_seconds 60

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl true
  def init(_opts) do
    # On startup, recover any stale analyses
    send(self(), :recover_on_startup)
    # Schedule periodic checks
    schedule_check()
    {:ok, %{last_check: DateTime.utc_now()}}
  end

  @impl true
  def handle_info(:recover_on_startup, state) do
    Logger.info("AnalysisRecovery: checking for stale analyses on startup...")

    stale = AnalysisOrchestrator.find_stale_analyses()

    case stale do
      [] ->
        Logger.info("AnalysisRecovery: no stale analyses found")

      analyses ->
        Logger.warning(
          "AnalysisRecovery: found #{length(analyses)} stale analyses, recovering..."
        )

        Enum.each(analyses, fn run ->
          Logger.warning("AnalysisRecovery: recovering analysis #{run.id} (#{run.product_name})")

          try do
            AnalysisOrchestrator.recover_stale_analysis(run.id)
          rescue
            e ->
              Logger.error(
                "AnalysisRecovery: failed to recover analysis #{run.id}: #{Exception.message(e)}"
              )
          end
        end)
    end

    {:noreply, %{state | last_check: DateTime.utc_now()}}
  end

  @impl true
  def handle_info(:periodic_check, state) do
    Logger.debug("AnalysisRecovery: periodic check...")

    stale = AnalysisOrchestrator.find_stale_analyses()

    case stale do
      [] ->
        :ok

      analyses ->
        Logger.warning(
          "AnalysisRecovery: periodic check found #{length(analyses)} stale analyses"
        )

        Enum.each(analyses, fn run ->
          try do
            AnalysisOrchestrator.recover_stale_analysis(run.id)
          rescue
            e ->
              Logger.error(
                "AnalysisRecovery: failed to recover analysis #{run.id}: #{Exception.message(e)}"
              )
          end
        end)
    end

    schedule_check()
    {:noreply, %{state | last_check: DateTime.utc_now()}}
  end

  defp schedule_check do
    Process.send_after(self(), :periodic_check, @check_interval_seconds * 1000)
  end
end
