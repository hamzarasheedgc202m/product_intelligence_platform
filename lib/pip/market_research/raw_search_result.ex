defmodule Pip.MarketResearch.RawSearchResult do
  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id

  schema "raw_search_results" do
    field :run_id, :binary_id
    field :query, :string
    field :provider, :string
    field :result_count, :integer
    field :results, :map
    field :fetched_at, :utc_datetime_usec

    timestamps(type: :utc_datetime_usec)
  end

  def changeset(struct, attrs) do
    struct
    |> cast(attrs, [:run_id, :query, :provider, :result_count, :results, :fetched_at])
    |> validate_required([:query, :provider])
  end
end
