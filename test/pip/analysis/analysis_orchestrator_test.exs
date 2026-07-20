defmodule Pip.Analysis.AnalysisOrchestratorTest do
  use Pip.DataCase, async: false
  use Oban.Testing, repo: Pip.Repo

  alias Pip.Repo
  alias Pip.Analysis
  alias Pip.Analysis.{AnalysisRun, WorkerResult, AnalysisOrchestrator}
  alias Pip.Accounts.User

  describe "valid_states/0" do
    test "returns all expected states" do
      states = AnalysisOrchestrator.valid_states()
      assert "idle" in states
      assert "completed" in states
      assert "failed" in states
      assert "timed_out" in states
      assert "cancelled" in states
      assert "completed_with_warnings" in states
      assert "completed_with_partial_data" in states
    end
  end

  describe "worker_timeout/1" do
    test "returns correct timeout for known workers" do
      assert AnalysisOrchestrator.worker_timeout("google_trends") == 60_000
      assert AnalysisOrchestrator.worker_timeout("pricing_analysis") == 90_000
      assert AnalysisOrchestrator.worker_timeout("supplier_discovery") == 180_000
      assert AnalysisOrchestrator.worker_timeout("identify_product") == 120_000
    end

    test "returns default 120s for unknown workers" do
      assert AnalysisOrchestrator.worker_timeout("unknown_worker") == 120_000
    end
  end

  describe "worker lists" do
    test "parallel_workers has 17 entries" do
      assert length(AnalysisOrchestrator.parallel_workers()) == 17
    end

    test "sequential_workers has 3 entries" do
      assert length(AnalysisOrchestrator.sequential_workers()) == 3
    end

    test "all_workers has 20 entries" do
      assert length(AnalysisOrchestrator.all_workers()) == 20
    end
  end

  describe "transition_state/2" do
    setup do
      user = insert_user!()

      {:ok, run} = Analysis.start_analysis("test product", user.id)

      # Reset to idle for testing transitions
      run |> AnalysisRun.changeset(%{status: "idle"}) |> Repo.update!()

      %{run: run}
    end

    test "valid transition: idle → queued", %{run: run} do
      assert {:ok, updated} = AnalysisOrchestrator.transition_state(run.id, "queued")
      assert updated.status == "queued"
    end

    test "valid transition: queued → preparing", %{run: run} do
      AnalysisOrchestrator.transition_state(run.id, "queued")
      assert {:ok, updated} = AnalysisOrchestrator.transition_state(run.id, "preparing")
      assert updated.status == "preparing"
    end

    test "valid full happy path: idle → ... → broadcasting → completed", %{run: run} do
      states =
        ~w(queued preparing searching collecting normalizing validating analyzing generating_reports calculating_scores saving_results broadcasting)

      Enum.reduce(states, run, fn state, _acc ->
        assert {:ok, updated} = AnalysisOrchestrator.transition_state(run.id, state)
        updated
      end)

      assert {:ok, final} = AnalysisOrchestrator.transition_state(run.id, "completed")
      assert final.status == "completed"
    end

    test "allows any active state to transition to failed", %{run: run} do
      AnalysisOrchestrator.transition_state(run.id, "queued")
      assert {:ok, updated} = AnalysisOrchestrator.transition_state(run.id, "failed")
      assert updated.status == "failed"
    end

    test "allows any active state to transition to timed_out", %{run: run} do
      AnalysisOrchestrator.transition_state(run.id, "queued")
      assert {:ok, updated} = AnalysisOrchestrator.transition_state(run.id, "timed_out")
      assert updated.status == "timed_out"
    end

    test "allows any active state to transition to cancelled", %{run: run} do
      AnalysisOrchestrator.transition_state(run.id, "queued")
      assert {:ok, updated} = AnalysisOrchestrator.transition_state(run.id, "cancelled")
      assert updated.status == "cancelled"
    end

    test "allows running → generating_reports (finalization from start_analysis state)", %{
      run: run
    } do
      # start_analysis sets status to "running" directly
      import Ecto.Query

      from(r in AnalysisRun, where: r.id == ^run.id)
      |> Repo.update_all(set: [status: "running"])

      run = Repo.get!(AnalysisRun, run.id)
      assert run.status == "running"

      assert {:ok, updated} =
               AnalysisOrchestrator.transition_state(run.id, "generating_reports")

      assert updated.status == "generating_reports"
    end

    test "rejects invalid transition: idle → completed", %{run: run} do
      assert {:error, {:invalid_transition, "idle", "completed"}} =
               AnalysisOrchestrator.transition_state(run.id, "completed")
    end

    test "rejects transition from terminal state: completed → queued", %{run: run} do
      run |> AnalysisRun.changeset(%{status: "completed"}) |> Repo.update!()

      assert {:error, {:invalid_transition, "completed", "queued"}} =
               AnalysisOrchestrator.transition_state(run.id, "queued")
    end

    test "rejects transition from failed to active state", %{run: run} do
      run |> AnalysisRun.changeset(%{status: "failed"}) |> Repo.update!()

      assert {:error, {:invalid_transition, "failed", "queued"}} =
               AnalysisOrchestrator.transition_state(run.id, "queued")
    end

    test "broadcasts on state transition" do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("broadcast test", user.id)
      run |> AnalysisRun.changeset(%{status: "idle"}) |> Repo.update!()

      Phoenix.PubSub.subscribe(Pip.PubSub, Analysis.topic(run.id))

      assert {:ok, _} = AnalysisOrchestrator.transition_state(run.id, "queued")

      assert_receive {:analysis_state_changed, %{from: "idle", to: "queued", run_id: _run_id}}
    end
  end

  describe "finalize_analysis/1" do
    setup do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("finalize test", user.id)

      # Create worker results in completed/timed_out states
      for {key, _idx} <- Enum.with_index(AnalysisOrchestrator.all_workers(), 1) do
        status = if key == "google_trends", do: "timed_out", else: "completed"

        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: status})
        |> Repo.update!()
      end

      %{run: run}
    end

    test "transitions through finalization chain and sets correct status", %{run: run} do
      assert {:ok, status} = AnalysisOrchestrator.finalize_analysis(run.id)
      assert status == "completed_with_warnings"

      run = Repo.get!(AnalysisRun, run.id)
      assert run.status == "completed_with_warnings"
      assert run.completed_workers == 19
      assert run.failed_workers == 1
      assert run.modules_completed == 19
      assert run.modules_failed == 1
      assert run.completed_at != nil
      assert run.completion_notes =~ "19/20 modules"
    end

    test "broadcasts report_ready and analysis_complete" do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("finalize broadcast test", user.id)
      Phoenix.PubSub.subscribe(Pip.PubSub, Analysis.topic(run.id))

      # Create all completed workers
      for key <- AnalysisOrchestrator.all_workers() do
        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: "completed"})
        |> Repo.update!()
      end

      AnalysisOrchestrator.finalize_analysis(run.id)

      assert_receive {:report_ready, %{run_id: _}}
      assert_receive {:analysis_complete, %{run_id: _, status: "completed"}}
    end
  end

  describe "worker_completed/2" do
    setup do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("worker complete test", user.id)
      %{run: run}
    end

    test "checks parallel completion when parallel worker finishes", %{run: run} do
      # Mark all parallel workers as completed
      for key <- AnalysisOrchestrator.parallel_workers() do
        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: "completed"})
        |> Repo.update!()
      end

      assert {:ok, _} = AnalysisOrchestrator.worker_completed(run.id, "identify_product")

      # Should have triggered SWOT
      swot = Repo.get_by!(WorkerResult, run_id: run.id, worker_key: "swot_generation")
      assert swot != nil
    end

    test "does not trigger SWOT when not all parallel workers are done", %{run: run} do
      # Mark only 5 of 17 as completed
      AnalysisOrchestrator.parallel_workers()
      |> Enum.take(5)
      |> Enum.each(fn key ->
        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: "completed"})
        |> Repo.update!()
      end)

      AnalysisOrchestrator.worker_completed(run.id, "identify_product")

      # Run state should still be running (not analyzing)
      run = Repo.get!(AnalysisRun, run.id)
      assert run.status == "running"
    end
  end

  describe "handle_worker_timeout/2" do
    setup do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("timeout test", user.id)
      %{run: run}
    end

    test "marks running worker as timed_out", %{run: run} do
      wr = Repo.get_by!(WorkerResult, run_id: run.id, worker_key: "google_trends")

      wr |> WorkerResult.changeset(%{status: "running"}) |> Repo.update!()

      AnalysisOrchestrator.handle_worker_timeout(run.id, "google_trends")

      wr = Repo.get!(WorkerResult, wr.id)
      assert wr.status == "timed_out"
    end

    test "skips already completed workers", %{run: run} do
      wr = Repo.get_by!(WorkerResult, run_id: run.id, worker_key: "google_trends")

      wr
      |> WorkerResult.changeset(%{status: "completed", completed_at: DateTime.utc_now()})
      |> Repo.update!()

      AnalysisOrchestrator.handle_worker_timeout(run.id, "google_trends")

      wr = Repo.get!(WorkerResult, wr.id)
      assert wr.status == "completed"
    end

    test "skips non-existent worker results", %{run: run} do
      # Should not raise
      AnalysisOrchestrator.handle_worker_timeout(run.id, "nonexistent_worker")
    end
  end

  describe "find_stale_analyses/0" do
    test "finds analyses stuck in running state past timeout" do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("stale test", user.id)

      # Set started_at to 20 minutes ago (past 15-minute global timeout)
      stale_time = DateTime.utc_now() |> DateTime.add(-20 * 60, :second)
      run |> AnalysisRun.changeset(%{started_at: stale_time}) |> Repo.update!()

      stale = AnalysisOrchestrator.find_stale_analyses()
      assert Enum.any?(stale, &(&1.id == run.id))
    end

    test "does not find recent analyses" do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("fresh test", user.id)

      stale = AnalysisOrchestrator.find_stale_analyses()
      refute Enum.any?(stale, &(&1.id == run.id))
    end
  end

  describe "critical module retry" do
    setup do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("critical retry test", user.id)
      %{run: run}
    end

    test "critical_modules/0 returns expected 8 modules", %{run: _run} do
      critical = AnalysisOrchestrator.critical_modules()
      assert map_size(critical) == 8
      assert Map.has_key?(critical, "internet_search")
      assert Map.has_key?(critical, "ecommerce_search")
      assert Map.has_key?(critical, "wholesale_market")
      assert Map.has_key?(critical, "google_trends")
      assert Map.has_key?(critical, "market_demand")
      assert Map.has_key?(critical, "supplier_discovery")
      assert Map.has_key?(critical, "pricing_analysis")
      assert Map.has_key?(critical, "organic_stores")
    end

    test "max_critical_retries/0 returns 2", %{run: _run} do
      assert AnalysisOrchestrator.max_critical_retries() == 2
    end

    test "get_retry_round/1 returns 0 for fresh run", %{run: run} do
      assert AnalysisOrchestrator.get_retry_round(run.id) == 0
    end

    test "check_parallel_completion triggers retry when critical module failed", %{run: run} do
      Phoenix.PubSub.subscribe(Pip.PubSub, Analysis.topic(run.id))

      # Mark all parallel workers as completed except google_trends which is failed
      for key <- AnalysisOrchestrator.parallel_workers() do
        status = if key == "google_trends", do: "failed", else: "completed"
        conf = if key == "google_trends", do: nil, else: 70

        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: status, confidence_score: conf})
        |> Repo.update!()
      end

      AnalysisOrchestrator.check_parallel_completion(run.id)

      # Should broadcast critical_retry_started
      assert_receive {:critical_retry_started,
                      %{
                        retry_round: 1,
                        modules: [%{worker_key: "google_trends", reason: "failed"}]
                      }}

      # google_trends should be reset to pending
      wr = Repo.get_by!(WorkerResult, run_id: run.id, worker_key: "google_trends")
      assert wr.status == "pending"
      assert wr.result_data == %{}
      assert wr.confidence_score == nil

      # retry_round should be incremented
      assert AnalysisOrchestrator.get_retry_round(run.id) == 1

      # An Oban job should have been enqueued for google_trends
      assert_enqueued(
        worker: Pip.Analysis.Workers.AnalysisDispatchWorker,
        args: %{
          run_id: run.id,
          worker_key: "google_trends",
          retry_round: 1
        }
      )
    end

    test "check_parallel_completion triggers retry for low confidence critical module", %{
      run: run
    } do
      Phoenix.PubSub.subscribe(Pip.PubSub, Analysis.topic(run.id))

      # Mark all parallel workers as completed, but internet_search has low confidence
      for key <- AnalysisOrchestrator.parallel_workers() do
        conf =
          if key == "internet_search",
            do: 20,
            else: 70

        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: "completed", confidence_score: conf})
        |> Repo.update!()
      end

      AnalysisOrchestrator.check_parallel_completion(run.id)

      # internet_search has confidence 20 < threshold 40, should retry
      assert_receive {:critical_retry_started,
                      %{
                        retry_round: 1,
                        modules: [
                          %{worker_key: "internet_search", reason: "low confidence (20% < 40%)"}
                        ]
                      }}

      wr = Repo.get_by!(WorkerResult, run_id: run.id, worker_key: "internet_search")
      assert wr.status == "pending"
    end

    test "check_parallel_completion proceeds to SWOT when all critical modules pass", %{
      run: run
    } do
      # Mark all parallel workers as completed with good confidence
      for key <- AnalysisOrchestrator.parallel_workers() do
        threshold = Map.get(AnalysisOrchestrator.critical_modules(), key, 0)
        conf = max(threshold + 10, 50)

        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: "completed", confidence_score: conf})
        |> Repo.update!()
      end

      AnalysisOrchestrator.check_parallel_completion(run.id)

      # Run should have transitioned to analyzing
      run = Repo.get!(AnalysisRun, run.id)
      assert run.status == "analyzing"
    end

    test "check_parallel_completion proceeds to SWOT after max retries exhausted", %{run: run} do
      # Set retry round to max
      run
      |> AnalysisRun.changeset(%{analysis_data: %{"critical_retry_round" => 2}})
      |> Repo.update!()

      # Mark all parallel workers as completed but with one failed critical
      for key <- AnalysisOrchestrator.parallel_workers() do
        status = if key == "google_trends", do: "failed", else: "completed"

        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: status, confidence_score: 70})
        |> Repo.update!()
      end

      AnalysisOrchestrator.check_parallel_completion(run.id)

      # Should proceed to SWOT despite failure (max retries exhausted)
      run = Repo.get!(AnalysisRun, run.id)
      assert run.status == "analyzing"
    end

    test "manual_retry_critical_modules/2 resets failed modules and enqueues", %{run: run} do
      Phoenix.PubSub.subscribe(Pip.PubSub, Analysis.topic(run.id))

      # Mark google_trends as failed
      Repo.get_by!(WorkerResult, run_id: run.id, worker_key: "google_trends")
      |> WorkerResult.changeset(%{status: "failed", failure_reason: "test failure"})
      |> Repo.update!()

      assert {:ok, :retried} =
               AnalysisOrchestrator.manual_retry_critical_modules(run.id, ["google_trends"])

      wr = Repo.get_by!(WorkerResult, run_id: run.id, worker_key: "google_trends")
      assert wr.status == "pending"
      assert wr.failure_reason == nil

      assert_enqueued(worker: Pip.Analysis.Workers.AnalysisDispatchWorker)
    end

    test "manual_retry_critical_modules/2 rejects non-critical modules", %{run: run} do
      assert {:error, :no_critical_modules} =
               AnalysisOrchestrator.manual_retry_critical_modules(run.id, [
                 "identify_product"
               ])
    end

    test "manual_retry_critical_modules/2 rejects after max retries", %{run: run} do
      run
      |> AnalysisRun.changeset(%{analysis_data: %{"critical_retry_round" => 2}})
      |> Repo.update!()

      assert {:error, :max_retries_exceeded} =
               AnalysisOrchestrator.manual_retry_critical_modules(run.id, ["google_trends"])
    end
  end

  # ── Helpers ──────────────────────────────────────────────────────────────

  defp insert_user! do
    %User{}
    |> User.registration_changeset(
      %{
        email: "orch-test-#{System.unique_integer()}@pip.local",
        password: "Test@password123",
        full_name: "Test User"
      },
      hash_password: true
    )
    |> Ecto.Changeset.put_change(:status, :active)
    |> Repo.insert!()
  end
end
