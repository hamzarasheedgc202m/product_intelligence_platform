defmodule Pip.Administration.AuditLog do
  @moduledoc "Immutable audit trail record for all platform actions."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "audit_logs" do
    # e.g. "product.created", "approval.approved"
    field :action, :string
    # e.g. "product", "workflow"
    field :resource_type, :string
    field :resource_id, :binary_id
    # Additional context (old/new values, etc.)
    field :metadata, :map
    field :ip_address, :string
    field :user_agent, :string
    field :performed_at, :utc_datetime_usec

    belongs_to :user, Pip.Accounts.User

    timestamps(updated_at: false)
  end

  def changeset(log, attrs) do
    log
    |> cast(attrs, [
      :action,
      :resource_type,
      :resource_id,
      :user_id,
      :metadata,
      :ip_address,
      :user_agent,
      :performed_at
    ])
    |> validate_required([:action, :resource_type, :performed_at])
  end
end
