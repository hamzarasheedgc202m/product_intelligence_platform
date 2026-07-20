defmodule Pip.Analysis.MarketIntelligenceFeaturesTest do
  use Pip.DataCase, async: false

  alias Pip.Analysis
  alias Pip.Accounts.User
  alias Pip.Repo

  test "captures a historical snapshot and structured supplier/competitor records" do
    user = insert_user!()
    {:ok, run} = Analysis.start_analysis("Pumpkin Seeds", user.id)

    attrs = %{
      product_name: "Pumpkin Seeds",
      overall_score: 82,
      demand_score: 78,
      competition_score: 70,
      supplier_score: 80,
      availability_score: 76,
      trend_score: 74,
      confidence_score: 90,
      recommendation: "launch_later"
    }

    worker_results = %{
      "supplier_discovery" => %{
        "notable_suppliers" => [
          %{"company" => "Green Valley", "location" => "Karachi", "type" => "Importer"}
        ]
      },
      "competitor_analysis" => %{
        "market_leaders" => [%{"name" => "Brand X", "positioning" => "premium"}]
      }
    }

    assert {:ok, snapshot} = Analysis.capture_historical_snapshot(run.id, attrs, worker_results)
    assert snapshot.score_overall == 82
    assert Repo.get_by(Pip.Analysis.SupplierResult, run_id: run.id)
    assert Repo.get_by(Pip.Analysis.CompetitorResult, run_id: run.id)
  end

  defp insert_user! do
    %User{}
    |> User.registration_changeset(
      %{
        email: "mi-test-#{System.unique_integer()}@pip.local",
        password: "Test@password123",
        full_name: "Market Intelligence Tester"
      },
      hash_password: true
    )
    |> Ecto.Changeset.put_change(:status, :active)
    |> Repo.insert!()
  end
end
