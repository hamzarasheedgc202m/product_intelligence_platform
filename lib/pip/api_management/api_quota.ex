defmodule Pip.APIManagement.APIQuota do
  @moduledoc "Tracks API quota usage per period (daily/monthly)."
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @periods ~w(daily monthly)a

  schema "api_quotas" do
    field :period, Ecto.Enum, values: @periods, default: :daily
    field :limit_value, :integer
    field :used_value, :integer, default: 0
    field :period_start, :utc_datetime
    field :period_end, :utc_datetime
    field :is_exceeded, :boolean, default: false

    belongs_to :api_provider, Pip.Acquisition.Schemas.APIProvider, foreign_key: :api_provider_id
    belongs_to :connector, Pip.Acquisition.Schemas.Connector, foreign_key: :connector_id

    timestamps()
  end

  def changeset(quota, attrs) do
    quota
    |> cast(attrs, [
      :period,
      :limit_value,
      :used_value,
      :period_start,
      :period_end,
      :is_exceeded,
      :api_provider_id,
      :connector_id
    ])
    |> validate_required([:period, :limit_value, :period_start, :period_end])
    |> validate_number(:limit_value, greater_than: 0)
  end

  def period_options, do: @periods
end
