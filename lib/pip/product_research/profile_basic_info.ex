defmodule Pip.ProductResearch.ProfileBasicInfo do
  @moduledoc "Profile section: profile_basic_info."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_basic_info" do
    field :product_full_name, :string
    field :product_description, :string
    field :product_category, :string
    field :product_subcategory, :string
    field :target_market, :string
    field :unique_selling_points, {:array, :string}, default: []
    field :origin_country, :string
    field :manufacturer_name, :string
    field :manufacturer_website, :string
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
      :product_full_name,
      :product_description,
      :product_category,
      :product_subcategory,
      :target_market,
      :unique_selling_points,
      :origin_country,
      :manufacturer_name,
      :manufacturer_website,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
