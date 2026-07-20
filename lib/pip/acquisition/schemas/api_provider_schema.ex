defmodule Pip.Acquisition.Schemas.APIProvider do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  schema "api_providers" do
    field :name, :string
    field :version, :string
    field :auth_type, :string
    field :rate_limits, :map
    field :daily_limit, :integer
    field :monthly_limit, :integer
    field :cost_per_month, :decimal
    field :status, :string
    field :owner, :string
    field :support_contact, :string
    field :documentation_url, :string
    field :production_url, :string
    field :sandbox_url, :string
    timestamps()
  end

  def changeset(provider, attrs) do
    provider
    |> cast(attrs, [
      :name,
      :version,
      :auth_type,
      :rate_limits,
      :daily_limit,
      :monthly_limit,
      :cost_per_month,
      :status,
      :owner,
      :support_contact,
      :documentation_url,
      :production_url,
      :sandbox_url
    ])
    |> validate_required([:name])
  end
end
