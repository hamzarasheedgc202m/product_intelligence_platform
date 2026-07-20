defmodule Pip.DecisionEngine.ApprovalWorkflow do
  @moduledoc "Approval workflow root record."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "approval_workflows" do
    field :status, Ecto.Enum,
      values: [:pending, :approved, :rejected, :withdrawn],
      default: :pending

    field :current_stage, :integer, default: 1
    field :completed_at, :utc_datetime_usec

    belongs_to :product, Pip.Catalog.Product
    belongs_to :product_score, Pip.DecisionEngine.ProductScore
    belongs_to :initiated_by_user, Pip.Accounts.User, foreign_key: :initiated_by

    has_many :stages, Pip.DecisionEngine.WorkflowStage, foreign_key: :workflow_id
    has_many :comments, Pip.DecisionEngine.WorkflowComment, foreign_key: :workflow_id

    timestamps()
  end

  def changeset(workflow, attrs) do
    workflow
    |> cast(attrs, [
      :product_id,
      :product_score_id,
      :initiated_by,
      :status,
      :current_stage,
      :completed_at
    ])
    |> validate_required([:product_id, :initiated_by])
    |> validate_number(:current_stage, greater_than_or_equal_to: 1, less_than_or_equal_to: 3)
  end
end
