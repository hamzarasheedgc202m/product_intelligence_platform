defmodule Pip.Acquisition.Schemas.ConnectorHealthLog do
  @moduledoc "Records connector health check history."
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @statuses ~w(healthy degraded unhealthy unknown)a

  schema "connector_health_logs" do
    field :status, Ecto.Enum, values: @statuses
    field :response_time_ms, :integer
    field :error_message, :string
    field :check_type, :string, default: "health_check"
    field :metadata, :map, default: %{}
    field :checked_at, :utc_datetime

    belongs_to :connector, Pip.Acquisition.Schemas.Connector, foreign_key: :connector_id

    timestamps()
  end

  def changeset(log, attrs) do
    log
    |> cast(attrs, [
      :status,
      :response_time_ms,
      :error_message,
      :check_type,
      :metadata,
      :checked_at,
      :connector_id
    ])
    |> validate_required([:status, :checked_at, :connector_id])
  end
end
