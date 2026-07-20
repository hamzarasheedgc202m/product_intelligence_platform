# Dev script: simulate_analysis_run.exs
# Usage: mix run dev_scripts/simulate_analysis_run.exs

Mix.Task.run("app.start")

alias Pip.Repo
alias Pip.Analysis
alias Pip.Accounts
alias Pip.Analysis.Workers

product_name = "Pumpkin Seeds"

# Ensure a user exists (system user)
user =
  case Accounts.get_user_by_email("dev@local") do
    nil ->
      hashed = Bcrypt.hash_pwd_salt("devpassword123")

      %Accounts.User{}
      |> Ecto.Changeset.change(%{email: "dev@local", full_name: "Dev User", hashed_password: hashed})
      |> Repo.insert!()

    u ->
      u
  end

{:ok, run} = Analysis.start_analysis(product_name, user.id)
IO.puts("Created run #{run.id} for #{product_name}")
parallel_workers = [
  "identify_product",
  "internet_search",
  "ecommerce_search",
  "organic_stores",
  "supplier_discovery",
  "google_trends",
  "market_demand",
  "customer_analysis",
  "storage_analysis",
  "packaging_analysis",
  "competitor_analysis",
  "pricing_analysis",
  "profitability_estimation",
  "risk_analysis"
]

# For deterministic simulation, call worker modules directly
Enum.each(parallel_workers, fn key ->
  mod = Map.fetch!(%{
    "identify_product" => Workers.IdentifyProductWorker,
    "internet_search" => Workers.InternetSearchWorker,
    "ecommerce_search" => Workers.EcommerceSearchWorker,
    "organic_stores" => Workers.OrganicStoresWorker,
    "supplier_discovery" => Workers.SupplierDiscoveryWorker,
    "google_trends" => Workers.GoogleTrendsWorker,
    "market_demand" => Workers.MarketDemandWorker,
    "customer_analysis" => Workers.CustomerAnalysisWorker,
    "storage_analysis" => Workers.StorageAnalysisWorker,
    "packaging_analysis" => Workers.PackagingAnalysisWorker,
    "competitor_analysis" => Workers.CompetitorAnalysisWorker,
    "pricing_analysis" => Workers.PricingAnalysisWorker,
    "profitability_estimation" => Workers.ProfitabilityWorker,
    "risk_analysis" => Workers.RiskAnalysisWorker
  }, key)

  IO.puts("Running #{key} -> #{inspect(mod)}")

  try do
    case mod.run(product_name, run.id) do
      {:ok, data} ->
        IO.puts("#{key} returned ok: " <> inspect(Map.keys(data)))
        Analysis.update_worker_result(run.id, key, %{status: "completed", result_data: data, completed_at: DateTime.utc_now()})
        Analysis.mark_worker_completed(run.id, :success)

      {:error, reason} ->
        IO.puts("#{key} returned error: #{inspect(reason)}")
        Analysis.update_worker_result(run.id, key, %{status: "failed", error_message: inspect(reason), completed_at: DateTime.utc_now()})
        Analysis.mark_worker_completed(run.id, :failure)

      {:waiting, _} ->
        IO.puts("#{key} returned waiting — treating as partial and marking failed for simulation")
        Analysis.update_worker_result(run.id, key, %{status: "failed", status_detail: "waiting in simulation"})
        Analysis.mark_worker_completed(run.id, :failure)

      other ->
        IO.puts("#{key} returned unexpected: #{inspect(other)} — marking failed")
        Analysis.update_worker_result(run.id, key, %{status: "failed", error_message: inspect(other)})
        Analysis.mark_worker_completed(run.id, :failure)
    end
  rescue
    e ->
      IO.puts("#{key} crashed: #{Exception.message(e)}")
      Analysis.update_worker_result(run.id, key, %{status: "failed", error_message: Exception.message(e)})
      Analysis.mark_worker_completed(run.id, :failure)
  end
end)

# Run final worker
IO.puts("Running final ai_recommendation")
case Workers.AIRecommendationWorker.run(product_name, run.id) do
  {:ok, _data} -> IO.puts("Final report generated successfully")
  {:error, reason} -> IO.puts("Final report failed: #{inspect(reason)}")
  {:waiting, info} -> IO.puts("Final worker waiting: #{inspect(info)}")
  other -> IO.puts("Final worker returned: #{inspect(other)}")
end

run = Analysis.get_run_with_report!(run.id)
IO.puts("Final run status: #{run.status}, report present: #{not is_nil(run.report)}")

if run.report do
  report = Repo.preload(run.report, [])
  IO.puts("Report id: #{report.id} — exec summary length: #{String.length(report.executive_summary || "")}")
end
