defmodule Pip.DecisionEngine.ScoreWeightConfig do
  @moduledoc """
  Score weight configuration — allows admins to tune dimension weights.

  Only one config can be active at a time.
  Weights must sum to exactly 1.0 (100%).

  Default weights defined in Phase 1 Business Analysis.
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @dimension_fields ~w[
    market_potential financial_viability supplier_reliability
    regulatory_compliance profit_margin demand_confidence
    storage_feasibility brand_fit risk_level time_to_market sustainability
  ]a

  schema "score_weight_configs" do
    field :name, :string
    field :description, :string
    field :is_active, :boolean, default: false

    # Weights as decimals (must sum to 1.0)
    # No DB-level defaults — populated by defaults/0 function
    field :market_potential, :decimal
    field :financial_viability, :decimal
    field :supplier_reliability, :decimal
    field :regulatory_compliance, :decimal
    field :profit_margin, :decimal
    field :demand_confidence, :decimal
    field :storage_feasibility, :decimal
    field :brand_fit, :decimal
    field :risk_level, :decimal
    field :time_to_market, :decimal
    field :sustainability, :decimal

    belongs_to :created_by_user, Pip.Accounts.User, foreign_key: :created_by

    timestamps()
  end

  def changeset(config, attrs) do
    config
    |> cast(attrs, [:name, :description, :is_active, :created_by] ++ @dimension_fields)
    |> validate_required([:name] ++ @dimension_fields)
    |> validate_weights_sum_to_one()
  end

  defp validate_weights_sum_to_one(changeset) do
    total =
      Enum.reduce(@dimension_fields, Decimal.new(0), fn field, acc ->
        weight = get_field(changeset, field) || Decimal.new(0)
        Decimal.add(acc, weight)
      end)

    if Decimal.compare(total, Decimal.new(1)) == :eq do
      changeset
    else
      add_error(
        changeset,
        :base,
        "All dimension weights must sum to exactly 1.0 (currently #{total})"
      )
    end
  end

  @doc "Returns default weights as a plain map (for ScoreCalculator)."
  def defaults do
    %{
      market_potential: 0.15,
      financial_viability: 0.15,
      supplier_reliability: 0.12,
      regulatory_compliance: 0.12,
      profit_margin: 0.12,
      demand_confidence: 0.10,
      storage_feasibility: 0.08,
      brand_fit: 0.08,
      risk_level: 0.05,
      time_to_market: 0.02,
      sustainability: 0.01
    }
  end
end
