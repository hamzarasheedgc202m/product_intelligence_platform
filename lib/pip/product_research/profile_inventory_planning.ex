defmodule Pip.ProductResearch.ProfileInventoryPlanning do
  @moduledoc "Profile section: profile_inventory_planning."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_inventory_planning" do
    field :reorder_point_units, :integer
    field :safety_stock_days, :integer
    field :min_stock_level, :integer
    field :max_stock_level, :integer
    field :abc_classification, Ecto.Enum, values: [:a, :b, :c], default: :b
    field :slow_moving_risk, Ecto.Enum, values: [:low, :medium, :high], default: :low
    field :inventory_notes, :string
    field :saved_by, :binary_id
    field :notes, :string

    belongs_to :profile, Pip.ProductResearch.ProductProfile

    timestamps()
  end

  @doc "Changeset for this profile section."
  def changeset(section, attrs) do
    section
    |> cast(attrs, [
      :profile_id,
      :reorder_point_units,
      :safety_stock_days,
      :min_stock_level,
      :max_stock_level,
      :abc_classification,
      :slow_moving_risk,
      :inventory_notes,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
