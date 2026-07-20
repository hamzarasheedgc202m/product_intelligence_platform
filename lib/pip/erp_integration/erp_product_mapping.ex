defmodule Pip.ERPIntegration.ERPProductMapping do
  @moduledoc "Tracks the mapping between PIP products and ERPNext items."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "erp_product_mappings" do
    field :erp_item_code, :string
    field :erp_item_name, :string
    field :last_synced_at, :utc_datetime_usec
    field :sync_count, :integer, default: 1

    belongs_to :product, Pip.Catalog.Product

    timestamps()
  end

  def changeset(mapping, attrs) do
    mapping
    |> cast(attrs, [:product_id, :erp_item_code, :erp_item_name, :last_synced_at, :sync_count])
    |> validate_required([:product_id, :erp_item_code])
    |> unique_constraint(:product_id)
    |> unique_constraint(:erp_item_code)
  end
end
