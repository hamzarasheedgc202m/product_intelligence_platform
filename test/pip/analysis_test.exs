defmodule Pip.AnalysisTest do
  use Pip.DataCase, async: false

  alias Pip.Repo
  alias Pip.Analysis
  alias Pip.Analysis.{AnalysisRun, WorkerResult}
  alias Pip.Accounts.User

  describe "start_analysis/2" do
    test "creates a run with 15 worker placeholders and increments version" do
      user = insert_user!()

      assert {:ok, run} = Analysis.start_analysis("Pumpkin Seeds", user.id)
      assert run.product_name == "Pumpkin Seeds"
      assert run.status == "running"
      assert run.version == 1
      assert run.total_workers == 20
      assert run.completed_workers == 0

      workers = Repo.all(from w in WorkerResult, where: w.run_id == ^run.id)
      assert length(workers) == 20

      assert {:ok, run2} = Analysis.start_analysis("pumpkin seeds", user.id)
      assert run2.version == 2
    end

    test "rejects blank product name" do
      user = insert_user!()
      assert {:error, "Product name cannot be blank"} = Analysis.start_analysis("  ", user.id)
    end
  end

  describe "get_run_with_report!/1" do
    test "preloads worker results and report" do
      user = insert_user!()
      {:ok, run} = Analysis.start_analysis("Chia Seeds", user.id)

      loaded = Analysis.get_run_with_report!(run.id)
      assert %AnalysisRun{} = loaded
      assert is_list(loaded.worker_results)
    end
  end

  describe "topic/1" do
    test "returns analysis-specific pubsub topic" do
      assert Analysis.topic("abc-123") == "analysis:abc-123"
    end
  end

  defp insert_user! do
    %User{}
    |> User.registration_changeset(
      %{
        email: "test-#{System.unique_integer()}@pip.local",
        password: "Test@password123",
        full_name: "Test User"
      },
      hash_password: true
    )
    |> Ecto.Changeset.put_change(:status, :active)
    |> Repo.insert!()
  end
end
