defmodule Pip.Acquisition.Schemas.ResearchJob do
  @moduledoc "Tracks data acquisition research jobs — scheduling, progress, results."
  use Ecto.Schema
  import Ecto.Changeset

  alias Pip.Accounts.User

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @job_types ~w(acquisition validation normalization full_pipeline scheduled manual)a
  @statuses ~w(pending queued running paused completed failed cancelled)a

  schema "research_jobs" do
    field :title, :string
    field :description, :string
    field :job_type, Ecto.Enum, values: @job_types, default: :acquisition
    field :status, Ecto.Enum, values: @statuses, default: :pending
    field :priority, :integer, default: 50
    field :progress, :float, default: 0.0
    field :total_items, :integer, default: 0
    field :processed_items, :integer, default: 0
    field :failed_items, :integer, default: 0
    field :connector_ids, {:array, :binary_id}, default: []
    field :params, :map, default: %{}
    field :result, :map
    field :error, :string
    field :started_at, :utc_datetime
    field :completed_at, :utc_datetime
    field :scheduled_at, :utc_datetime

    belongs_to :created_by_user, User, foreign_key: :created_by_user_id
    has_many :manual_uploads, Pip.ManualResearch.ManualUpload
    has_many :normalized_products, Pip.Acquisition.Schemas.NormalizedProduct

    timestamps()
  end

  def changeset(job, attrs) do
    job
    |> cast(attrs, [
      :title,
      :description,
      :job_type,
      :status,
      :priority,
      :progress,
      :total_items,
      :processed_items,
      :failed_items,
      :connector_ids,
      :params,
      :result,
      :error,
      :started_at,
      :completed_at,
      :scheduled_at,
      :created_by_user_id
    ])
    |> validate_required([:title, :job_type])
    |> validate_number(:priority, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
    |> validate_number(:progress, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
  end

  def status_options, do: @statuses
  def job_type_options, do: @job_types
end
