defmodule Pip.ProductResearch.ProfileVersion do
  @moduledoc "Immutable version snapshot of a product profile at a point in time."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  schema "profile_versions" do
    field :version_number, :integer
    # Full JSONB snapshot of all section data
    field :snapshot, :map
    # Why was this version created?
    field :reason, :string

    belongs_to :profile, Pip.ProductResearch.ProductProfile
    belongs_to :created_by_user, Pip.Accounts.User, foreign_key: :created_by

    # Versions are immutable
    timestamps(updated_at: false)
  end

  def changeset(version, attrs) do
    version
    |> cast(attrs, [:profile_id, :version_number, :snapshot, :reason, :created_by])
    |> validate_required([:profile_id, :version_number, :snapshot])
    |> validate_number(:version_number, greater_than: 0)
  end
end
