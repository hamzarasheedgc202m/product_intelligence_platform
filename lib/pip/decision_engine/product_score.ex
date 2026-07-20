defmodule Pip.DecisionEngine.ProductScore do
  @moduledoc "Product score schema — stores all 11 dimension scores and the final weighted total."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @recommendations ~w[strongly_recommend recommend conditional caution reject]a

  schema "product_scores" do
    # 11 Dimension scores (0-100)
    field :market_potential, :integer
    field :financial_viability, :integer
    field :supplier_reliability, :integer
    field :regulatory_compliance, :integer
    field :profit_margin, :integer
    field :demand_confidence, :integer
    field :storage_feasibility, :integer
    field :brand_fit, :integer
    field :risk_level, :integer
    field :time_to_market, :integer
    field :sustainability, :integer

    # Final weighted score (0-100)
    field :final_score, :integer

    # System-derived recommendation (no manual override)
    field :recommendation, Ecto.Enum, values: @recommendations

    field :scored_at, :utc_datetime_usec
    field :score_version, :integer, default: 1

    belongs_to :product_profile, Pip.ProductResearch.ProductProfile
    belongs_to :calculated_by_user, Pip.Accounts.User, foreign_key: :calculated_by
    belongs_to :weight_config, Pip.DecisionEngine.ScoreWeightConfig

    timestamps()
  end

  @dimension_fields ~w[
    market_potential financial_viability supplier_reliability
    regulatory_compliance profit_margin demand_confidence
    storage_feasibility brand_fit risk_level time_to_market sustainability
  ]a

  def changeset(score, attrs) do
    score
    |> cast(
      attrs,
      @dimension_fields ++
        [
          :final_score,
          :recommendation,
          :product_profile_id,
          :calculated_by,
          :weight_config_id,
          :scored_at,
          :score_version
        ]
    )
    |> validate_required([:product_profile_id, :final_score, :recommendation])
    |> validate_scores()
    |> validate_number(:final_score, greater_than_or_equal_to: 0, less_than_or_equal_to: 100)
  end

  defp validate_scores(changeset) do
    Enum.reduce(@dimension_fields, changeset, fn field, cs ->
      validate_number(cs, field,
        greater_than_or_equal_to: 0,
        less_than_or_equal_to: 100
      )
    end)
  end

  @doc "Returns a human-readable label for a recommendation."
  def recommendation_label(:strongly_recommend), do: "Strongly Recommend"
  def recommendation_label(:recommend), do: "Recommend"
  def recommendation_label(:conditional), do: "Conditional"
  def recommendation_label(:caution), do: "Proceed with Caution"
  def recommendation_label(:reject), do: "Do Not Proceed"
  def recommendation_label(_), do: "Unknown"

  @doc "Returns CSS color class for a recommendation."
  def recommendation_color(:strongly_recommend), do: "success"
  def recommendation_color(:recommend), do: "info"
  def recommendation_color(:conditional), do: "warning"
  def recommendation_color(:caution), do: "warning"
  def recommendation_color(:reject), do: "error"
  def recommendation_color(_), do: "neutral"
end
