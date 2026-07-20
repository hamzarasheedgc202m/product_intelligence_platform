defmodule Pip.Validation.ValidationResult do
  @moduledoc "Stores validation results for each product source record."
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @statuses ~w(passed failed warning pending)a

  schema "validation_results" do
    field :rules, :map, default: %{}
    field :status, Ecto.Enum, values: @statuses, default: :pending
    field :errors, :map, default: %{}
    field :confidence, :float, default: 0.0

    belongs_to :product_source, Pip.Acquisition.Schemas.ProductSource,
      foreign_key: :product_source_id

    timestamps()
  end

  def changeset(result, attrs) do
    result
    |> cast(attrs, [:rules, :status, :errors, :confidence, :product_source_id])
    |> validate_required([:status])
    |> validate_inclusion(:status, @statuses)
  end

  def status_options, do: @statuses
end
