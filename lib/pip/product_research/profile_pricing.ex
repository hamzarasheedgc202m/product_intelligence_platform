defmodule Pip.ProductResearch.ProfilePricing do
  @moduledoc "Profile section: profile_pricing."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_pricing" do
    field :cogs_per_unit, :decimal
    field :target_selling_price, :decimal
    field :currency, :string, default: "PKR"
    field :vat_applicable, :boolean, default: true
    field :min_order_qty, :integer
    field :moq_unit, :string
    field :price_validity_days, :integer
    field :incoterms, :string
    field :payment_terms, :string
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
      :cogs_per_unit,
      :target_selling_price,
      :currency,
      :vat_applicable,
      :min_order_qty,
      :moq_unit,
      :price_validity_days,
      :incoterms,
      :payment_terms,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
