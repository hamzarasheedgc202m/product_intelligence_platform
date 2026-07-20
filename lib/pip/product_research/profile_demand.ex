defmodule Pip.ProductResearch.ProfileDemand do
  @moduledoc "Profile section: profile_demand."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_demand" do
    field :monthly_forecast_units, :integer
    field :seasonality_pattern, :string
    field :peak_season_months, {:array, :integer}, default: []
    field :demand_trend, Ecto.Enum, values: [:growing, :stable, :declining], default: :stable
    field :market_size_sar, :decimal
    field :market_size_pkr, :decimal
    field :search_volume_monthly, :integer
    field :need_category, :string
    field :demand_drivers, :string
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
      :monthly_forecast_units,
      :seasonality_pattern,
      :peak_season_months,
      :demand_trend,
      :market_size_sar,
      :market_size_pkr,
      :search_volume_monthly,
      :need_category,
      :demand_drivers,
      :saved_by,
      :notes
    ])
    |> validate_required([:profile_id])
  end
end
