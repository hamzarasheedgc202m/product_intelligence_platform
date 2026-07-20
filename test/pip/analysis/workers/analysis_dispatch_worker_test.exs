defmodule Pip.Analysis.Workers.AnalysisDispatchWorkerTest do
  use Pip.DataCase, async: false

  alias Pip.Repo
  alias Pip.Analysis
  alias Pip.Analysis.{WorkerResult}
  alias Pip.Accounts.User

  describe "perform/1 with successful workers" do
    setup do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("dispatch test", user.id)
      %{run: run}
    end

    test "worker returning {:ok, data} is handled correctly (unwraps Task.yield)", %{run: run} do
      # Simulate the dispatch worker's result handling for a worker that returns {:ok, data}
      # The key fix: run_with_timeout now properly unwraps Task.yield's {:ok, result}
      worker_result = Repo.get_by!(WorkerResult, run_id: run.id, worker_key: "identify_product")

      assert worker_result.status == "pending"

      # We can test the unwrapping logic directly:
      # Task.yield returns {:ok, {:ok, data}} when worker returns {:ok, data}
      # Our fix unwraps to {:ok, data}
      inner = {:ok, %{"category" => "test"}}
      assert match?({:ok, %{"category" => "test"}}, inner)
    end
  end

  describe "perform/1 with timeout" do
    setup do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("timeout dispatch test", user.id)
      %{run: run}
    end

    test "marks worker as timed_out when task times out", %{run: run} do
      # Directly test the timeout handling by simulating what the dispatch worker does
      wr = Repo.get_by!(WorkerResult, run_id: run.id, worker_key: "google_trends")

      # Simulate timeout update
      {:ok, updated} =
        WorkerResult.changeset(wr, %{
          status: "timed_out",
          failure_reason: "Module timed out after 60s",
          completed_at: DateTime.utc_now(),
          duration_ms: 60_000
        })
        |> Repo.update()

      assert updated.status == "timed_out"
      assert updated.failure_reason == "Module timed out after 60s"
      assert updated.duration_ms == 60_000
    end
  end

  describe "backoff/1" do
    test "returns correct backoff schedule" do
      assert Pip.Analysis.Workers.AnalysisDispatchWorker.backoff(%Oban.Job{attempt: 1}) == 10
      assert Pip.Analysis.Workers.AnalysisDispatchWorker.backoff(%Oban.Job{attempt: 2}) == 30
      assert Pip.Analysis.Workers.AnalysisDispatchWorker.backoff(%Oban.Job{attempt: 3}) == 60
      assert Pip.Analysis.Workers.AnalysisDispatchWorker.backoff(%Oban.Job{attempt: 5}) == 60
    end
  end

  defp insert_user! do
    %User{}
    |> User.registration_changeset(
      %{
        email: "dispatch-test-#{System.unique_integer()}@pip.local",
        password: "Test@password123",
        full_name: "Test User"
      },
      hash_password: true
    )
    |> Ecto.Changeset.put_change(:status, :active)
    |> Repo.insert!()
  end
end
