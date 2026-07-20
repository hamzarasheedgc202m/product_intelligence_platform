defmodule Pip.Repo.Migrations.AddUniqueIndexReportRunId do
  use Ecto.Migration

  def change do
    create unique_index(:product_intelligence_reports, [:run_id],
             name: :product_intel_reports_run_id_idx
           )
  end
end
