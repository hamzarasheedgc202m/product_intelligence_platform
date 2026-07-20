defmodule Pip.Catalog.Certification do
  @moduledoc "Product certification types (Halal, Organic, ISO, etc.)"

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "certifications" do
    field :code, :string
    field :name, :string
    field :issuing_body, :string
    field :description, :string
    field :is_active, :boolean, default: true

    timestamps()
  end

  def changeset(cert, attrs) do
    cert
    |> cast(attrs, [:code, :name, :issuing_body, :description, :is_active])
    |> validate_required([:code, :name])
    |> unique_constraint(:code)
  end
end
