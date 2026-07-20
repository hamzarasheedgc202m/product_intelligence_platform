defmodule Pip.DecisionEngine.WorkflowStage do
  @moduledoc "Individual approval stage within a workflow."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "workflow_stages" do
    field :stage_number, :integer
    field :required_role, :string

    field :status, Ecto.Enum,
      values: [:waiting, :pending, :approved, :rejected],
      default: :waiting

    field :decided_at, :utc_datetime_usec

    belongs_to :workflow, Pip.DecisionEngine.ApprovalWorkflow
    belongs_to :decided_by_user, Pip.Accounts.User, foreign_key: :decided_by

    has_many :comments, Pip.DecisionEngine.WorkflowComment, foreign_key: :stage_id

    timestamps()
  end

  def changeset(stage, attrs) do
    stage
    |> cast(attrs, [
      :workflow_id,
      :stage_number,
      :required_role,
      :status,
      :decided_by,
      :decided_at
    ])
    |> validate_required([:workflow_id, :stage_number, :required_role])
  end

  def decision_changeset(stage, attrs) do
    stage
    |> cast(attrs, [:status, :decided_by, :decided_at])
    |> validate_required([:status, :decided_by, :decided_at])
    |> validate_inclusion(:status, [:approved, :rejected])
  end
end
