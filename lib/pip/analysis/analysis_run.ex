defmodule Pip.Analysis.AnalysisRun do
  @moduledoc """
  Schema for a product analysis run.

  One run is created each time a user clicks "Analyze Product".
  Tracks overall progress across all 20 workers (17 parallel + 3 sequential).
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "product_analysis_runs" do
    field :product_name, :string
    field :status, :string, default: "pending"
    field :total_workers, :integer, default: 20
    field :completed_workers, :integer, default: 0
    field :failed_workers, :integer, default: 0
    field :version, :integer, default: 1
    field :started_at, :utc_datetime_usec
    field :completed_at, :utc_datetime_usec
    field :error_message, :string
    field :completion_notes, :string
    field :modules_completed, :integer, default: 0
    field :modules_failed, :integer, default: 0
    field :analysis_data, :map, default: %{}

    belongs_to :product, Pip.Catalog.Product, foreign_key: :product_id
    belongs_to :triggered_by_user, Pip.Accounts.User, foreign_key: :triggered_by

    has_many :worker_results, Pip.Analysis.WorkerResult, foreign_key: :run_id
    has_one :report, Pip.Analysis.IntelligenceReport, foreign_key: :run_id

    has_one :market_intelligence_snapshot, Pip.Analysis.MarketIntelligenceSnapshot,
      foreign_key: :run_id

    timestamps(type: :utc_datetime_usec)
  end

  @statuses ~w(
    idle queued preparing searching collecting normalizing
    validating analyzing generating_reports calculating_scores
    saving_results broadcasting running pending
    completed completed_with_warnings completed_with_partial_data
    completed_partial failed timed_out cancelled
  )

  def changeset(run, attrs) do
    run
    |> cast(attrs, [
      :product_name,
      :status,
      :total_workers,
      :completed_workers,
      :failed_workers,
      :version,
      :started_at,
      :completed_at,
      :error_message,
      :completion_notes,
      :analysis_data,
      :modules_completed,
      :modules_failed,
      :product_id,
      :triggered_by
    ])
    |> validate_required([:product_name])
    |> validate_inclusion(:status, @statuses)
    |> validate_number(:completed_workers, greater_than_or_equal_to: 0)
  end

  @doc "Progress percentage (0-100)."
  def progress_pct(%__MODULE__{} = run) do
    if run.total_workers > 0 do
      round(run.completed_workers / run.total_workers * 100)
    else
      0
    end
  end
end
