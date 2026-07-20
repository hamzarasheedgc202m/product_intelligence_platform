defmodule Pip.APIManagement.APIUsageLog do
  @moduledoc "Tracks every API call for usage monitoring and cost estimation."
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "api_usage_logs" do
    field :endpoint, :string
    field :method, :string
    field :status_code, :integer
    field :response_time_ms, :integer
    field :request_size_bytes, :integer
    field :response_size_bytes, :integer
    field :cost, :decimal, default: 0
    field :error_message, :string
    field :metadata, :map, default: %{}
    field :used_at, :utc_datetime

    belongs_to :api_provider, Pip.Acquisition.Schemas.APIProvider, foreign_key: :api_provider_id
    belongs_to :connector, Pip.Acquisition.Schemas.Connector, foreign_key: :connector_id

    timestamps()
  end

  def changeset(log, attrs) do
    log
    |> cast(attrs, [
      :endpoint,
      :method,
      :status_code,
      :response_time_ms,
      :request_size_bytes,
      :response_size_bytes,
      :cost,
      :error_message,
      :metadata,
      :used_at,
      :api_provider_id,
      :connector_id
    ])
    |> validate_required([:used_at])
  end
end
