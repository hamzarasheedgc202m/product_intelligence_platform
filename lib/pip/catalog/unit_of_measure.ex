defmodule Pip.Catalog.UnitOfMeasure do
  @moduledoc "Unit of measure reference data (kg, g, L, mL, pcs, etc.)"

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "units_of_measure" do
    field :symbol, :string
    field :name, :string

    field :unit_type, Ecto.Enum,
      values: [:weight, :volume, :length, :count, :area, :time],
      default: :count

    timestamps()
  end

  def changeset(uom, attrs) do
    uom
    |> cast(attrs, [:symbol, :name, :unit_type])
    |> validate_required([:symbol, :name, :unit_type])
    |> unique_constraint(:symbol)
  end
end
