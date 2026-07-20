defmodule Pip.Acquisition.Schemas.ProductSource do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "product_sources" do
    field :source_url, :string
    field :payload, :map
    field :collected_at, :utc_datetime
    belongs_to :product, Pip.Acquisition.Schemas.Product, type: :binary_id
    belongs_to :connector, Pip.Acquisition.Schemas.Connector, type: :binary_id
    timestamps()
  end

  def changeset(ps, attrs) do
    ps
    |> cast(attrs, [:source_url, :payload, :collected_at, :product_id, :connector_id])
    |> validate_required([:payload])
  end
end
