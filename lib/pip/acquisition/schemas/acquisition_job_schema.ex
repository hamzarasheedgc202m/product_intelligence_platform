defmodule Pip.Acquisition.Schemas.AcquisitionJob do
  @moduledoc "Tracks individual acquisition run jobs per connector."
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @statuses ~w(pending running completed failed cancelled)a

  schema "acquisition_jobs" do
    field :status, Ecto.Enum, values: @statuses, default: :pending
    field :attempts, :integer, default: 0
    field :started_at, :utc_datetime
    field :finished_at, :utc_datetime
    field :meta, :map, default: %{}

    belongs_to :connector, Pip.Acquisition.Schemas.Connector, foreign_key: :connector_id

    timestamps()
  end

  def changeset(job, attrs) do
    job
    |> cast(attrs, [:status, :attempts, :started_at, :finished_at, :meta, :connector_id])
    |> validate_required([:status])
  end
end
