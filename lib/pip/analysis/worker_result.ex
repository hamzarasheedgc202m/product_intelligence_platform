defmodule Pip.Analysis.WorkerResult do
  @moduledoc """
  Schema for a single module's result within an analysis run.

  Supports 20 modules with full fault-tolerance:
  - confidence_score: 0-100 showing data reliability
  - failure_reason: human-readable explanation (not just "failed")
  - retry_count: how many times retried
  - status_detail: detailed status message
  - data_sources: list of URLs/sources used
  - module_number: 1-20 ordering
  """
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "analysis_worker_results" do
    field :worker_key, :string
    field :module_number, :integer
    field :status, :string, default: "pending"
    # pending | running | completed | failed | partial | skipped | retrying
    field :status_detail, :string
    field :result_data, :map, default: %{}
    field :confidence_score, :integer
    field :failure_reason, :string
    field :retry_count, :integer, default: 0
    field :data_sources, {:array, :string}, default: []
    field :error_message, :string
    field :started_at, :utc_datetime_usec
    field :completed_at, :utc_datetime_usec
    field :duration_ms, :integer

    belongs_to :run, Pip.Analysis.AnalysisRun, foreign_key: :run_id

    timestamps(type: :utc_datetime_usec)
  end

  @all_statuses ~w(pending running completed failed partial skipped retrying timed_out cancelled)

  def changeset(result, attrs) do
    result
    |> cast(attrs, [
      :run_id,
      :worker_key,
      :module_number,
      :status,
      :status_detail,
      :result_data,
      :confidence_score,
      :failure_reason,
      :retry_count,
      :data_sources,
      :error_message,
      :started_at,
      :completed_at,
      :duration_ms
    ])
    |> validate_required([:run_id, :worker_key])
    |> validate_inclusion(:status, @all_statuses)
    |> validate_number(:confidence_score, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
  end
end
