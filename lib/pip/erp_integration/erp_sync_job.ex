defmodule Pip.ERPIntegration.ERPSyncJob do
  @moduledoc "Audit log for each ERPNext synchronization attempt."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "erp_sync_jobs" do
    field :status, Ecto.Enum, values: [:pending, :running, :completed, :failed], default: :pending
    field :erp_item_code, :string
    field :payload_sent, :map
    field :response_received, :map
    field :error_message, :string
    field :attempt_number, :integer, default: 1
    field :started_at, :utc_datetime_usec
    field :completed_at, :utc_datetime_usec

    belongs_to :product, Pip.Catalog.Product
    belongs_to :triggered_by_user, Pip.Accounts.User, foreign_key: :triggered_by

    timestamps()
  end

  def changeset(job, attrs) do
    job
    |> cast(attrs, [
      :product_id,
      :triggered_by,
      :status,
      :erp_item_code,
      :payload_sent,
      :response_received,
      :error_message,
      :attempt_number,
      :started_at,
      :completed_at
    ])
    |> validate_required([:product_id])
  end
end
