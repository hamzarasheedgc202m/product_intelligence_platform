defmodule Pip.DecisionEngine.WorkflowComment do
  @moduledoc "Approval stage comment with audit trail."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "workflow_comments" do
    field :comment, :string
    field :decision, Ecto.Enum, values: [:approved, :rejected, :comment], default: :comment

    belongs_to :workflow, Pip.DecisionEngine.ApprovalWorkflow
    belongs_to :stage, Pip.DecisionEngine.WorkflowStage
    belongs_to :user, Pip.Accounts.User

    timestamps(updated_at: false)
  end

  def changeset(comment, attrs) do
    comment
    |> cast(attrs, [:workflow_id, :stage_id, :user_id, :comment, :decision])
    |> validate_required([:workflow_id, :user_id, :comment])
    |> validate_length(:comment, min: 1, max: 5000)
  end
end
