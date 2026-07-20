defmodule Pip.Analysis.CompetitorResult do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "competitor_results" do
    field :competitor_name, :string
    field :positioning, :string
    field :market_share, :string
    field :signals, :map, default: %{}

    belongs_to :run, Pip.Analysis.AnalysisRun, foreign_key: :run_id

    timestamps(type: :utc_datetime_usec)
  end

  def changeset(result, attrs) do
    result
    |> cast(attrs, [:run_id, :competitor_name, :positioning, :market_share, :signals])
    |> validate_required([:run_id, :competitor_name])
  end
end
