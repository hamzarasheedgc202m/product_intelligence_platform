defmodule Pip.Analysis.Workers.AnalysisDispatchWorker do
  @moduledoc """
  Single Oban worker that dispatches to the correct analysis sub-worker
  based on `worker_key`.

  Using one dispatch worker keeps the Oban queue simple while routing
  to specialized worker modules.

  Features:
  - Per-module timeout protection via Task with timeout
  - Automatic retry with backoff (10s, 30s, 60s)
  - Orchestrator integration for state tracking
  - Never leaves a worker in "Running" state permanently
  """

  use Oban.Worker,
    queue: :analysis,
    max_attempts: 3,
    unique: [period: 300, fields: [:args, :queue]]

  require Logger

  alias Pip.Analysis
  alias Pip.Analysis.Workers
  alias Pip.Analysis.AnalysisOrchestrator

  @worker_map %{
    "identify_product" => Workers.IdentifyProductWorker,
    "internet_search" => Workers.InternetSearchWorker,
    "google_shopping" => Workers.GoogleShoppingWorker,
    "ecommerce_search" => Workers.EcommerceSearchWorker,
    "organic_stores" => Workers.OrganicStoresWorker,
    "supplier_discovery" => Workers.SupplierDiscoveryWorker,
    "manufacturer_discovery" => Workers.ManufacturerDiscoveryWorker,
    "wholesale_market" => Workers.WholesaleMarketWorker,
    "pricing_analysis" => Workers.PricingAnalysisWorker,
    "google_trends" => Workers.GoogleTrendsWorker,
    "market_demand" => Workers.MarketDemandWorker,
    "customer_analysis" => Workers.CustomerAnalysisWorker,
    "storage_analysis" => Workers.StorageAnalysisWorker,
    "packaging_analysis" => Workers.PackagingAnalysisWorker,
    "competitor_analysis" => Workers.CompetitorAnalysisWorker,
    "risk_analysis" => Workers.RiskAnalysisWorker,
    "profitability_estimation" => Workers.ProfitabilityWorker,
    "swot_generation" => Workers.SWOTGenerationWorker,
    "ai_recommendation" => Workers.AIRecommendationWorker,
    "final_intelligence" => Workers.FinalIntelligenceWorker
  }

  @parallel_keys AnalysisOrchestrator.parallel_workers()

  @impl Oban.Worker
  def perform(%Oban.Job{
        args: %{"run_id" => run_id, "worker_key" => "timeout_checker"}
      }) do
    Logger.info("Global timeout checker triggered for run #{run_id}")
    Analysis.handle_timeout(run_id)
    :ok
  end

  def perform(%Oban.Job{
        attempt: attempt,
        args: %{"run_id" => run_id, "product_name" => product_name, "worker_key" => key} = args
      }) do
    retry_round = Map.get(args, "retry_round", 0)
    started_at = System.monotonic_time(:millisecond)
    timeout_ms = AnalysisOrchestrator.worker_timeout(key)

    Logger.info("Analysis worker starting",
      run_id: run_id,
      worker: key,
      timeout_ms: timeout_ms,
      attempt: attempt,
      retry_round: retry_round
    )

    # Mark as running
    Analysis.update_worker_result(run_id, key, %{
      status: "running",
      status_detail: "Processing module (attempt #{attempt})...",
      started_at: DateTime.utc_now()
    })

    # Broadcast start to LiveView
    Analysis.broadcast(run_id, :worker_started, %{worker_key: key})

    worker_mod = Map.fetch!(@worker_map, key)

    # Run the worker with timeout protection
    result = run_with_timeout(worker_mod, product_name, run_id, timeout_ms, key)

    elapsed_ms = System.monotonic_time(:millisecond) - started_at

    case result do
      {:ok, :timeout} ->
        # Worker timed out — mark as timed out and continue
        Analysis.update_worker_result(run_id, key, %{
          status: "timed_out",
          failure_reason: "Module timed out after #{div(timeout_ms, 1000)}s",
          error_message: "Worker exceeded per-module timeout",
          completed_at: DateTime.utc_now(),
          duration_ms: elapsed_ms
        })

        Analysis.broadcast(run_id, :worker_timed_out, %{worker_key: key, reason: "timeout"})
        Analysis.mark_worker_completed(run_id, :failure)

        if key in @parallel_keys do
          Analysis.check_and_trigger_next_stage(run_id)
        else
          AnalysisOrchestrator.check_sequential_completion(run_id, key)
        end

        Logger.warning("Analysis worker timed out",
          run_id: run_id,
          worker: key,
          timeout_s: div(timeout_ms, 1000)
        )

        :ok

      {:waiting, _} ->
        Logger.info("Analysis worker waiting to retry", run_id: run_id, worker: key)
        :ok

      {:ok, data} ->
        confidence =
          Map.get(data, "confidence_score") ||
            Map.get(data, "data_confidence") ||
            Map.get(data, :confidence_score) ||
            Map.get(data, :data_confidence)

        Analysis.update_worker_result(run_id, key, %{
          status: "completed",
          result_data: data,
          confidence_score: confidence,
          completed_at: DateTime.utc_now(),
          duration_ms: elapsed_ms
        })

        Analysis.broadcast(run_id, :worker_completed, %{worker_key: key, data: data})
        Analysis.mark_worker_completed(run_id, :success)

        # Stage orchestration
        if key in @parallel_keys do
          Analysis.check_and_trigger_next_stage(run_id)
        else
          AnalysisOrchestrator.check_sequential_completion(run_id, key)
        end

        Logger.info("Analysis worker completed",
          run_id: run_id,
          worker: key,
          ms: elapsed_ms
        )

        :ok

      {:error, reason} ->
        if attempt < 3 do
          Analysis.update_worker_result(run_id, key, %{
            status: "retrying",
            status_detail: "Attempt #{attempt} failed — retrying",
            retry_count: attempt,
            error_message: inspect(reason),
            completed_at: DateTime.utc_now(),
            duration_ms: elapsed_ms
          })

          Analysis.broadcast(run_id, :worker_retrying, %{
            worker_key: key,
            attempt: attempt,
            reason: inspect(reason)
          })

          Logger.warning("Analysis worker will retry",
            run_id: run_id,
            worker: key,
            attempt: attempt,
            reason: inspect(reason)
          )

          {:error, reason}
        else
          Analysis.update_worker_result(run_id, key, %{
            status: "failed",
            failure_reason: human_readable_failure(reason),
            error_message: inspect(reason),
            retry_count: attempt,
            completed_at: DateTime.utc_now(),
            duration_ms: elapsed_ms
          })

          Analysis.broadcast(run_id, :worker_failed, %{worker_key: key, reason: inspect(reason)})
          Analysis.mark_worker_completed(run_id, :failure)

          if key in @parallel_keys do
            Analysis.check_and_trigger_next_stage(run_id)
          else
            AnalysisOrchestrator.check_sequential_completion(run_id, key)
          end

          Logger.error("Analysis worker failed after retries",
            run_id: run_id,
            worker: key,
            attempt: attempt,
            reason: inspect(reason)
          )

          :ok
        end

      {:EXIT, reason} ->
        # Task exited abnormally
        Analysis.update_worker_result(run_id, key, %{
          status: "failed",
          failure_reason: "Worker process exited abnormally",
          error_message: inspect(reason),
          retry_count: attempt,
          completed_at: DateTime.utc_now(),
          duration_ms: elapsed_ms
        })

        Analysis.broadcast(run_id, :worker_failed, %{worker_key: key, reason: inspect(reason)})
        Analysis.mark_worker_completed(run_id, :failure)

        if key in @parallel_keys do
          Analysis.check_and_trigger_next_stage(run_id)
        else
          AnalysisOrchestrator.check_sequential_completion(run_id, key)
        end

        Logger.error("Analysis worker exited abnormally",
          run_id: run_id,
          worker: key,
          reason: inspect(reason)
        )

        :ok
    end
  end

  # Custom backoff schedule (seconds): attempt 1 -> 10s, attempt 2 -> 30s, attempt 3 -> 60s
  @impl Oban.Worker
  def backoff(%Oban.Job{attempt: attempt}) do
    case attempt do
      1 -> 10
      2 -> 30
      _ -> 60
    end
  end

  # ── Private ────────────────────────────────────────────────────────────────

  defp run_with_timeout(worker_mod, product_name, run_id, timeout_ms, key) do
    task =
      Task.async(fn ->
        try do
          worker_mod.run(product_name, run_id)
        rescue
          e ->
            Logger.error("Worker #{key} crashed: #{Exception.message(e)}")
            {:error, Exception.message(e)}
        end
      end)

    case Task.yield(task, timeout_ms) || Task.shutdown(task, :brutal_kill) do
      nil ->
        {:ok, :timeout}

      {:exit, reason} ->
        {:EXIT, reason}

      {:ok, worker_result} ->
        worker_result
    end
  end

  defp human_readable_failure(reason) do
    cond do
      is_binary(reason) -> reason
      match?({:blocked, _}, reason) -> "Google blocked request"
      true -> inspect(reason)
    end
  end
end
