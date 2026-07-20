defmodule Pip.Analysis.MarketIntelligenceSnapshot do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "market_intelligence_snapshots" do
    field :product_name, :string
    field :score_overall, :integer
    field :score_demand, :integer
    field :score_competition, :integer
    field :score_supplier, :integer
    field :score_availability, :integer
    field :score_trend, :integer
    field :confidence_score, :integer
    field :recommendation, :string
    field :snapshot_data, :map, default: %{}

    belongs_to :run, Pip.Analysis.AnalysisRun, foreign_key: :run_id

    timestamps(type: :utc_datetime_usec)
  end

  def changeset(snapshot, attrs) do
    snapshot
    |> cast(attrs, [
      :run_id,
      :product_name,
      :score_overall,
      :score_demand,
      :score_competition,
      :score_supplier,
      :score_availability,
      :score_trend,
      :confidence_score,
      :recommendation,
      :snapshot_data
    ])
    |> validate_required([:run_id, :product_name])
  end
end
