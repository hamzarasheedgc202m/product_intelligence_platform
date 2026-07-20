defmodule Pip.Catalog.Country do
  @moduledoc "Country reference data — used for origin countries, supplier locations."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "countries" do
    # ISO 3166-1 alpha-2
    field :code, :string
    field :name, :string
    field :name_ar, :string
    field :region, :string
    field :is_active, :boolean, default: true

    timestamps()
  end

  def changeset(country, attrs) do
    country
    |> cast(attrs, [:code, :name, :name_ar, :region, :is_active])
    |> validate_required([:code, :name])
    |> validate_length(:code, is: 2)
    |> update_change(:code, &String.upcase/1)
    |> unique_constraint(:code)
  end
end
