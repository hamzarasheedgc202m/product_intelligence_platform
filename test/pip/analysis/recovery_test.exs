defmodule Pip.Analysis.RecoveryTest do
  use Pip.DataCase, async: false

  alias Pip.Repo
  alias Pip.Analysis
  alias Pip.Analysis.{AnalysisRun, WorkerResult, AnalysisOrchestrator}
  alias Pip.Accounts.User

  describe "recover_stale_analyses via orchestrator" do
    test "marks unfinished workers as timed_out and finalizes" do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("recovery test", user.id)

      # Simulate some workers completed, some stuck in running
      completed_keys = Enum.take(AnalysisOrchestrator.parallel_workers(), 10)
      stuck_keys = AnalysisOrchestrator.parallel_workers() -- completed_keys

      for key <- completed_keys do
        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: "completed", completed_at: DateTime.utc_now()})
        |> Repo.update!()
      end

      for key <- stuck_keys do
        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: "running"})
        |> Repo.update!()
      end

      AnalysisOrchestrator.recover_stale_analysis(run.id)

      run = Repo.get!(AnalysisRun, run.id)
      assert run.status in ["completed_with_warnings", "completed_with_partial_data", "failed"]
      assert run.completed_at != nil

      # All stuck workers should be timed_out
      stuck_workers =
        Repo.all(
          from wr in WorkerResult, where: wr.run_id == ^run.id and wr.worker_key in ^stuck_keys
        )

      assert Enum.all?(stuck_workers, &(&1.status == "timed_out"))
    end
  end

  describe "find_stale_analyses/0" do
    test "finds analyses older than global timeout in running state" do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("stale find test", user.id)

      # Set started_at to 20 minutes ago
      old_time = DateTime.utc_now() |> DateTime.add(-20 * 60, :second)
      run |> AnalysisRun.changeset(%{started_at: old_time}) |> Repo.update!()

      stale = AnalysisOrchestrator.find_stale_analyses()
      assert length(stale) >= 1
      assert Enum.any?(stale, &(&1.id == run.id))
    end

    test "does not find recently started analyses" do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("fresh find test", user.id)

      stale = AnalysisOrchestrator.find_stale_analyses()
      refute Enum.any?(stale, &(&1.id == run.id))
    end

    test "does not find analyses already in terminal state" do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("terminal test", user.id)

      run
      |> AnalysisRun.changeset(%{
        status: "completed",
        completed_at: DateTime.utc_now(),
        started_at: DateTime.add(DateTime.utc_now(), -20 * 60, :second)
      })
      |> Repo.update!()

      stale = AnalysisOrchestrator.find_stale_analyses()
      refute Enum.any?(stale, &(&1.id == run.id))
    end
  end

  describe "handle_global_timeout/1" do
    test "marks all unfinished workers as timed_out and finalizes" do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("global timeout test", user.id)

      # Complete some, leave others pending
      for key <- Enum.take(AnalysisOrchestrator.parallel_workers(), 8) do
        Repo.get_by!(WorkerResult, run_id: run.id, worker_key: key)
        |> WorkerResult.changeset(%{status: "completed", completed_at: DateTime.utc_now()})
        |> Repo.update!()
      end

      AnalysisOrchestrator.handle_global_timeout(run.id)

      run = Repo.get!(AnalysisRun, run.id)
      assert run.status in ["completed_with_warnings", "completed_with_partial_data", "failed"]
      assert run.completed_at != nil

      # All remaining workers should be timed_out
      remaining =
        Repo.all(
          from wr in WorkerResult,
            where: wr.run_id == ^run.id and wr.status not in ["completed", "timed_out"]
        )

      assert remaining == []
    end
  end

  defp insert_user! do
    %User{}
    |> User.registration_changeset(
      %{
        email: "recovery-test-#{System.unique_integer()}@pip.local",
        password: "Test@password123",
        full_name: "Test User"
      },
      hash_password: true
    )
    |> Ecto.Changeset.put_change(:status, :active)
    |> Repo.insert!()
  end
end
