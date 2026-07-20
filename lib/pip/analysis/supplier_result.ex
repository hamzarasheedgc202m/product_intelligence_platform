defmodule Pip.Analysis.SupplierResult do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "supplier_results" do
    field :company_name, :string
    field :company_type, :string
    field :location, :string
    field :source_url, :string
    field :signals, :map, default: %{}

    belongs_to :run, Pip.Analysis.AnalysisRun, foreign_key: :run_id

    timestamps(type: :utc_datetime_usec)
  end

  def changeset(result, attrs) do
    result
    |> cast(attrs, [:run_id, :company_name, :company_type, :location, :source_url, :signals])
    |> validate_required([:run_id, :company_name])
  end
end
