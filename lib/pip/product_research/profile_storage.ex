defmodule Pip.ProductResearch.ProfileStorage do
  @moduledoc "Profile section: profile_storage."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_storage" do
    field :storage_temp_min_c, :decimal
    field :storage_temp_max_c, :decimal
    field :humidity_pct_max, :decimal
    field :requires_cold_chain, :boolean, default: false
    field :storage_conditions, :string
    field :special_handling, :string
    field :warehouse_class, :string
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
      :storage_temp_min_c,
      :storage_temp_max_c,
      :humidity_pct_max,
      :requires_cold_chain,
      :storage_conditions,
      :special_handling,
      :warehouse_class,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
