defmodule Pip.MarketResearch.Supplier do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "suppliers" do
    field :name, :string
    field :website, :string
    field :phone, :string
    field :address, :string
    field :source_urls, :map
    field :metadata, :map
    field :canonical_supplier_id, :binary_id

    timestamps(type: :utc_datetime_usec)
  end

  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:name, :website, :phone, :address, :source_urls, :metadata])
    |> validate_required([:name])
  end
end
