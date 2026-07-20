defmodule Pip.Acquisition.Schemas.ErrorLog do
  @moduledoc "Centralized error logging for connectors, validation, normalization, and AI."
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @severities ~w(debug info warning error critical)a

  schema "error_logs" do
    field :source, :string
    field :source_id, :binary_id
    field :error_type, :string
    field :error_message, :string
    field :stacktrace, :string
    field :context, :map, default: %{}
    field :severity, Ecto.Enum, values: @severities, default: :error
    field :resolved, :boolean, default: false
    field :resolved_at, :utc_datetime

    belongs_to :resolved_by_user, Pip.Accounts.User, foreign_key: :resolved_by_user_id

    timestamps()
  end

  def changeset(log, attrs) do
    log
    |> cast(attrs, [
      :source,
      :source_id,
      :error_type,
      :error_message,
      :stacktrace,
      :context,
      :severity,
      :resolved,
      :resolved_at,
      :resolved_by_user_id
    ])
    |> validate_required([:source, :error_type, :error_message])
  end

  def severity_options, do: @severities
end
