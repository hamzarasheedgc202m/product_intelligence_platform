defmodule Pip.Analysis.AnalysisOrchestrator do
  @moduledoc """
  Centralized state machine and orchestrator for product analysis runs.

  Responsibilities:
  - Tracks every analysis run through defined states
  - Enforces state transitions (never skips a state)
  - Manages worker lifecycle (start, track, complete, fail, timeout)
  - Triggers sequential pipeline stages (swot → ai_rec → final)
  - **Quality gate**: automatically retries critical modules that failed or
    produced low-confidence data before advancing to the sequential phase
  - Generates reports when all required workers finish
  - Broadcasts all state transitions via PubSub
  - Only this module may change the final analysis status

  ## Critical Module Retry

  Some modules are mandatory for a meaningful analysis. If they fail,
  timeout, or return data below a confidence threshold, they are
  automatically retried up to `@max_critical_retries` times before
  the pipeline advances to SWOT generation.

  ## State Machine
  idle → queued → preparing → searching → collecting → normalizing →
  validating → analyzing → generating_reports → calculating_scores →
  saving_results → broadcasting → completed/failed/timed_out/cancelled
  """

  import Ecto.Query
  require Logger

  alias Pip.Repo
  alias Pip.Analysis
  alias Pip.Analysis.{AnalysisRun, WorkerResult}

  @parallel_workers ~w(
    identify_product internet_search google_shopping ecommerce_search
    organic_stores competitor_analysis supplier_discovery
    manufacturer_discovery wholesale_market pricing_analysis
    google_trends market_demand customer_analysis storage_analysis
    packaging_analysis risk_analysis profitability_estimation
  )

  @sequential_workers ~w(swot_generation ai_recommendation final_intelligence)

  @all_workers @parallel_workers ++ @sequential_workers

  @valid_states ~w(
    idle queued preparing searching collecting normalizing
    validating analyzing generating_reports calculating_scores
    saving_results broadcasting completed completed_with_warnings
    completed_with_partial_data failed timed_out cancelled
  )

  @worker_timeouts %{
    "identify_product" => 120_000,
    "internet_search" => 120_000,
    "google_shopping" => 120_000,
    "ecommerce_search" => 120_000,
    "organic_stores" => 120_000,
    "competitor_analysis" => 120_000,
    "supplier_discovery" => 180_000,
    "manufacturer_discovery" => 180_000,
    "wholesale_market" => 120_000,
    "pricing_analysis" => 90_000,
    "google_trends" => 60_000,
    "market_demand" => 120_000,
    "customer_analysis" => 120_000,
    "storage_analysis" => 120_000,
    "packaging_analysis" => 120_000,
    "risk_analysis" => 120_000,
    "profitability_estimation" => 120_000,
    "swot_generation" => 180_000,
    "ai_recommendation" => 180_000,
    "final_intelligence" => 120_000
  }

  # ── Critical Modules ──────────────────────────────────────────────────────
  # These modules MUST produce real data for the analysis to be meaningful.
  # If they fail, timeout, or return data below the confidence threshold,
  # they are automatically retried before advancing to the sequential phase.
  #
  # Key reasons these are critical:
  # - internet_search: feeds Google Search data into pricing, trends, competitors
  # - ecommerce_search: provides live Pakistani market listings (Daraz, etc.)
  # - wholesale_market: wholesale pricing and mandi rates
  # - google_trends: demand signals, seasonality, search interest
  # - market_demand: demand scoring, popularity, saturation
  # - supplier_discovery: supply chain and manufacturer data
  # - pricing_analysis: retail/wholesale price ranges (depends on market data)
  # - organic_stores: retail market presence and pricing

  @critical_modules %{
    "internet_search" => 40,
    "ecommerce_search" => 30,
    "wholesale_market" => 35,
    "google_trends" => 25,
    "market_demand" => 30,
    "supplier_discovery" => 25,
    "pricing_analysis" => 30,
    "organic_stores" => 25
  }

  @max_critical_retries 2

  @global_timeout_minutes 15

  def parallel_workers, do: @parallel_workers
  def sequential_workers, do: @sequential_workers
  def all_workers, do: @all_workers
  def worker_timeout(worker_key), do: Map.get(@worker_timeouts, worker_key, 120_000)
  def global_timeout_minutes, do: @global_timeout_minutes
  def critical_modules, do: @critical_modules
  def max_critical_retries, do: @max_critical_retries

  def valid_states, do: @valid_states

  @doc """
  Transition an analysis run to a new state. Validates the transition is allowed.
  Only this function may change the analysis status.
  """
  def transition_state(run_id, new_state) when new_state in @valid_states do
    run = Repo.get!(AnalysisRun, run_id)
    old_state = run.status

    if valid_transition?(old_state, new_state) do
      run
      |> AnalysisRun.changeset(%{
        status: new_state,
        completed_at: if(terminal_state?(new_state), do: DateTime.utc_now(), else: nil)
      })
      |> Repo.update()
      |> case do
        {:ok, updated} ->
          Analysis.broadcast(run_id, :analysis_state_changed, %{
            from: old_state,
            to: new_state,
            run_id: run_id
          })

          Logger.info("Analysis #{run_id} transitioned: #{old_state} → #{new_state}")
          {:ok, updated}

        {:error, changeset} ->
          Logger.error("Failed to transition analysis #{run_id}: #{inspect(changeset)}")
          {:error, changeset}
      end
    else
      Logger.warning("Invalid transition for analysis #{run_id}: #{old_state} → #{new_state}")

      {:error, {:invalid_transition, old_state, new_state}}
    end
  end

  def transition_state(_run_id, new_state) do
    Logger.error("Invalid state: #{new_state}")
    {:error, {:invalid_state, new_state}}
  end

  @doc """
  Called when a worker completes. Checks if all parallel workers are done
  and triggers the next sequential stage.
  """
  def worker_completed(run_id, worker_key) do
    if worker_key in @parallel_workers do
      check_parallel_completion(run_id)
    else
      check_sequential_completion(run_id, worker_key)
    end
  end

  @doc """
  Check if all parallel workers are done, and if so, trigger SWOT generation.

  Before advancing, runs a **quality gate** on critical modules. If any
  critical module failed, timed out, or produced data below its confidence
  threshold — and retries remain — those modules are reset and re-enqueued
  instead of advancing to SWOT.
  """
  def check_parallel_completion(run_id) do
    done_count =
      from(wr in WorkerResult,
        where: wr.run_id == ^run_id and wr.worker_key in ^@parallel_workers,
        where: wr.status in ["completed", "failed", "partial", "timed_out"]
      )
      |> Repo.aggregate(:count)

    if done_count >= length(@parallel_workers) do
      Logger.info(
        "All #{done_count} parallel workers done for run #{run_id} — running quality gate"
      )

      case check_critical_quality(run_id) do
        {:ok, :passed} ->
          Logger.info("Quality gate passed for run #{run_id} — triggering SWOT")
          transition_state(run_id, "analyzing")
          enqueue_sequential_worker(run_id, "swot_generation")

        {:retry, failed_modules} ->
          retry_round = get_retry_round(run_id)

          if retry_round < @max_critical_retries do
            Logger.warning(
              "Quality gate failed for run #{run_id}: #{inspect(failed_modules)} — retry round #{retry_round + 1}/#{@max_critical_retries}"
            )

            retry_critical_modules(run_id, failed_modules, retry_round + 1)
          else
            Logger.warning(
              "Quality gate failed for run #{run_id} but max retries (#{@max_critical_retries}) exhausted — proceeding with degraded data"
            )

            transition_state(run_id, "analyzing")
            enqueue_sequential_worker(run_id, "swot_generation")
          end
      end
    else
      Logger.debug(
        "Parallel completion check for run #{run_id}: #{done_count}/#{@parallel_workers |> length()} done"
      )
    end
  end

  @doc """
  Check sequential chain completion. When a sequential worker finishes,
  enqueue the next one.
  """
  def check_sequential_completion(run_id, completed_key) do
    case completed_key do
      "swot_generation" ->
        enqueue_sequential_worker(run_id, "ai_recommendation")

      "ai_recommendation" ->
        enqueue_sequential_worker(run_id, "final_intelligence")

      "final_intelligence" ->
        finalize_analysis(run_id)

      _ ->
        :ok
    end
  end

  @doc """
  Enqueue a sequential worker.
  """
  def enqueue_sequential_worker(run_id, worker_key) do
    run = Repo.get!(AnalysisRun, run_id)

    worker_result =
      Repo.get_by(WorkerResult, run_id: run_id, worker_key: worker_key)

    if worker_result && worker_result.status == "pending" do
      %{run_id: run_id, product_name: run.product_name, worker_key: worker_key}
      |> Pip.Analysis.Workers.AnalysisDispatchWorker.new()
      |> Oban.insert()
      |> case do
        {:ok, _} ->
          Logger.info("Enqueued sequential worker #{worker_key} for run #{run_id}")
          {:ok, :enqueued}

        {:error, reason} ->
          Logger.error("Failed to enqueue #{worker_key} for run #{run_id}: #{inspect(reason)}")
          {:error, reason}
      end
    else
      Logger.debug("Sequential worker #{worker_key} already processed for run #{run_id}")
      {:ok, :already_processed}
    end
  end

  @doc """
  Called by the final intelligence worker after saving the report.
  This is the ONLY place that marks an analysis as truly complete.
  """
  def finalize_analysis(run_id) do
    run =
      Repo.get!(AnalysisRun, run_id)
      |> Repo.preload([:worker_results])

    completed_count =
      Enum.count(run.worker_results, fn wr ->
        wr.status in ["completed", "partial"]
      end)

    failed_count =
      Enum.count(run.worker_results, fn wr ->
        wr.status in ["failed", "timed_out"]
      end)

    status =
      cond do
        failed_count == 0 -> "completed"
        completed_count > 0 and failed_count > 0 -> "completed_with_warnings"
        completed_count > 0 -> "completed_with_partial_data"
        true -> "failed"
      end

    completion_notes =
      "Completed #{completed_count}/#{@all_workers |> length()} modules. " <>
        "#{failed_count} modules failed or timed out."

    transition_state(run_id, "generating_reports")
    transition_state(run_id, "calculating_scores")
    transition_state(run_id, "saving_results")

    run
    |> AnalysisRun.changeset(%{
      completion_notes: completion_notes,
      modules_completed: completed_count,
      modules_failed: failed_count,
      completed_workers: completed_count,
      failed_workers: failed_count
    })
    |> Repo.update()

    transition_state(run_id, "broadcasting")

    Analysis.broadcast(run_id, :report_ready, %{run_id: run_id})
    Analysis.broadcast(run_id, :analysis_complete, %{run_id: run_id, status: status})

    transition_state(run_id, status)

    Logger.info("Analysis #{run_id} finalized with status: #{status}")
    {:ok, status}
  end

  @doc """
  Handle global timeout for an analysis. Called by the recovery system.
  Times out all unfinished workers and forces finalization.
  """
  def handle_global_timeout(run_id) do
    Logger.warning("Global timeout triggered for analysis #{run_id}")

    unfinished =
      from(wr in WorkerResult,
        where: wr.run_id == ^run_id,
        where: wr.status not in ["completed", "failed", "partial", "timed_out", "cancelled"]
      )
      |> Repo.all()

    Enum.each(unfinished, fn wr ->
      wr
      |> WorkerResult.changeset(%{
        status: "timed_out",
        failure_reason: "Global analysis timeout",
        error_message: "Analysis exceeded global timeout of #{@global_timeout_minutes} minutes",
        completed_at: DateTime.utc_now()
      })
      |> Repo.update!()

      Analysis.broadcast(run_id, :worker_timed_out, %{
        worker_key: wr.worker_key,
        reason: "Global timeout"
      })
    end)

    finalize_analysis(run_id)
  end

  @doc """
  Handle per-worker timeout. Called when a specific worker exceeds its timeout.
  """
  def handle_worker_timeout(run_id, worker_key) do
    Logger.warning("Worker timeout: #{worker_key} for run #{run_id}")

    case Repo.get_by(WorkerResult, run_id: run_id, worker_key: worker_key) do
      nil ->
        :ok

      wr when wr.status in ["completed", "failed", "partial", "timed_out"] ->
        :ok

      wr ->
        wr
        |> WorkerResult.changeset(%{
          status: "timed_out",
          failure_reason: "Worker timeout",
          error_message: "Module exceeded timeout of #{worker_timeout(worker_key) / 1000}s",
          completed_at: DateTime.utc_now()
        })
        |> Repo.update!()

        Analysis.broadcast(run_id, :worker_timed_out, %{
          worker_key: worker_key,
          reason: "Worker timeout"
        })

        if worker_key in @parallel_workers do
          check_parallel_completion(run_id)
        else
          check_sequential_completion(run_id, worker_key)
        end
    end
  end

  @doc """
  Recover a stale analysis that was left in 'running' state.
  Called by the recovery system on application startup.
  """
  def recover_stale_analysis(run_id) do
    Logger.warning("Recovering stale analysis #{run_id}")

    _run = Repo.get!(AnalysisRun, run_id)

    unfinished =
      from(wr in WorkerResult,
        where: wr.run_id == ^run_id,
        where: wr.status in ["pending", "running", "retrying"]
      )
      |> Repo.all()

    Enum.each(unfinished, fn wr ->
      wr
      |> WorkerResult.changeset(%{
        status: "timed_out",
        failure_reason: "Application restart recovery",
        error_message: "Analysis was interrupted and recovered on restart",
        completed_at: DateTime.utc_now()
      })
      |> Repo.update!()
    end)

    finalize_analysis(run_id)
  end

  @doc """
  Find all analyses that are stuck in a terminal 'running' state for too long.
  """
  def find_stale_analyses do
    cutoff =
      DateTime.utc_now()
      |> DateTime.add(-@global_timeout_minutes * 60, :second)

    from(r in AnalysisRun,
      where: r.status == "running",
      where: r.started_at < ^cutoff or r.inserted_at < ^cutoff
    )
    |> Repo.all()
  end

  @doc """
  Manually retry specific critical modules for a run.
  Resets their worker results and re-enqueues their Oban jobs.
  Can be called from the LiveView UI.
  """
  def manual_retry_critical_modules(run_id, worker_keys) do
    retry_round = get_retry_round(run_id)

    if retry_round >= @max_critical_retries do
      Logger.warning("Manual retry requested for run #{run_id} but max retries already exhausted")
      {:error, :max_retries_exceeded}
    else
      # Filter to only actual critical modules
      critical_keys = Enum.filter(worker_keys, &Map.has_key?(@critical_modules, &1))

      if critical_keys == [] do
        {:error, :no_critical_modules}
      else
        # Build {key, reason} tuples — reason is "manual_retry" for manual triggers
        failed_tuples = Enum.map(critical_keys, &{&1, "manual_retry"})
        retry_critical_modules(run_id, failed_tuples, retry_round + 1)
      end
    end
  end

  @doc """
  Returns the current retry round for an analysis run.
  """
  def get_retry_round(run_id) do
    run = Repo.get!(AnalysisRun, run_id)
    get_in(run.analysis_data, ["critical_retry_round"]) || 0
  end

  # ── Quality Gate (Critical Module Retry) ──────────────────────────────────

  defp check_critical_quality(run_id) do
    critical_keys = Map.keys(@critical_modules)

    failed =
      for worker_key <- critical_keys do
        wr =
          from(wr in WorkerResult,
            where: wr.run_id == ^run_id and wr.worker_key == ^worker_key
          )
          |> Repo.one()

        if wr do
          threshold = Map.fetch!(@critical_modules, worker_key)
          failed? = wr.status in ["failed", "timed_out"]
          low_confidence? = not is_nil(wr.confidence_score) and wr.confidence_score < threshold

          if failed? or low_confidence? do
            reason =
              cond do
                failed? -> wr.status
                low_confidence? -> "low confidence (#{wr.confidence_score}% < #{threshold}%)"
              end

            Logger.debug("Critical module #{worker_key} failed quality gate: #{reason}")
            {worker_key, reason}
          end
        end
      end
      |> Enum.reject(&is_nil/1)

    if failed == [] do
      {:ok, :passed}
    else
      {:retry, failed}
    end
  end

  defp retry_critical_modules(run_id, failed_modules, retry_round) do
    run = Repo.get!(AnalysisRun, run_id)
    product_name = run.product_name

    # Update retry round in analysis_data
    updated_data = Map.put(run.analysis_data || %{}, "critical_retry_round", retry_round)
    run |> AnalysisRun.changeset(%{analysis_data: updated_data}) |> Repo.update!()

    # Track which modules are being retried and why
    retry_info =
      Enum.map(failed_modules, fn {key, reason} -> %{worker_key: key, reason: reason} end)

    Analysis.broadcast(run_id, :critical_retry_started, %{
      retry_round: retry_round,
      max_retries: @max_critical_retries,
      modules: retry_info
    })

    # Reset and re-enqueue each failed critical module
    Enum.each(failed_modules, fn {worker_key, _reason} ->
      wr = Repo.get_by!(WorkerResult, run_id: run_id, worker_key: worker_key)

      if wr do
        wr
        |> WorkerResult.changeset(%{
          status: "pending",
          result_data: %{},
          confidence_score: nil,
          failure_reason: nil,
          error_message: nil,
          started_at: nil,
          completed_at: nil,
          duration_ms: nil
        })
        |> Repo.update!()

        # Decrement completed_workers so the count stays accurate
        from(r in AnalysisRun, where: r.id == ^run_id)
        |> Repo.update_all(inc: [completed_workers: -1])
      end

      # Enqueue with retry_round in args to bypass Oban unique constraint
      %{
        run_id: run_id,
        product_name: product_name,
        worker_key: worker_key,
        retry_round: retry_round
      }
      |> Pip.Analysis.Workers.AnalysisDispatchWorker.new()
      |> Oban.insert!()
    end)

    Logger.info(
      "Retrying #{length(failed_modules)} critical modules for run #{run_id} (round #{retry_round}/#{@max_critical_retries})"
    )

    {:ok, :retried}
  end

  # ── Private ──────────────────────────────────────────────────────────────

  defp valid_transition?(old, new) do
    case {old, new} do
      {"idle", "queued"} ->
        true

      {"queued", "preparing"} ->
        true

      {"preparing", "searching"} ->
        true

      {"searching", "collecting"} ->
        true

      {"collecting", "normalizing"} ->
        true

      {"normalizing", "validating"} ->
        true

      {"validating", "analyzing"} ->
        true

      {"analyzing", "generating_reports"} ->
        true

      # Allow "running" (set by start_analysis) to jump to finalization chain
      {"running", "generating_reports"} ->
        true

      {"running", "analyzing"} ->
        true

      {"generating_reports", "calculating_scores"} ->
        true

      {"calculating_scores", "saving_results"} ->
        true

      {"saving_results", "broadcasting"} ->
        true

      {"broadcasting", "completed"} ->
        true

      {"broadcasting", "completed_with_warnings"} ->
        true

      {"broadcasting", "completed_with_partial_data"} ->
        true

      {"broadcasting", "failed"} ->
        true

      # Allow any active state to go to failed/timed_out/cancelled
      {old, "failed"}
      when old not in [
             "completed",
             "completed_with_warnings",
             "completed_with_partial_data",
             "failed",
             "timed_out",
             "cancelled"
           ] ->
        true

      {old, "timed_out"}
      when old not in [
             "completed",
             "completed_with_warnings",
             "completed_with_partial_data",
             "failed",
             "timed_out",
             "cancelled"
           ] ->
        true

      {old, "cancelled"}
      when old not in [
             "completed",
             "completed_with_warnings",
             "completed_with_partial_data",
             "failed",
             "timed_out",
             "cancelled"
           ] ->
        true

      # Direct jump to saving_results (for immediate completion paths)
      {"saving_results", s}
      when s in ["completed", "completed_with_warnings", "completed_with_partial_data", "failed"] ->
        true

      _ ->
        false
    end
  end

  defp terminal_state?("completed"), do: true
  defp terminal_state?("completed_with_warnings"), do: true
  defp terminal_state?("completed_with_partial_data"), do: true
  defp terminal_state?("failed"), do: true
  defp terminal_state?("timed_out"), do: true
  defp terminal_state?("cancelled"), do: true
  defp terminal_state?(_), do: false
end
