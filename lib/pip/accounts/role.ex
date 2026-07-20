defmodule Pip.Accounts.Role do
  @moduledoc """
  Role schema for the Accounts context.

  Defines the 11 platform roles with slug-based identification.

  ## Roles (from Phase 1 Business Analysis)
  - `super_admin`        — Full platform access
  - `admin`              — Platform configuration
  - `product_manager`    — Owns product lifecycle
  - `researcher`         — Fills product profiles
  - `analyst`            — Reads all data, generates reports
  - `approver_l1`        — Department head approval
  - `approver_l2`        — Senior management approval
  - `approver_l3`        — C-level final approval
  - `erp_operator`       — Triggers ERPNext syncs
  - `supplier_manager`   — Manages supplier data
  - `viewer`             — Read-only access
  """

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @valid_slugs ~w[
    super_admin admin product_manager researcher analyst
    approver_l1 approver_l2 approver_l3
    erp_operator supplier_manager viewer
  ]

  schema "roles" do
    field :slug, :string
    field :name, :string
    field :description, :string
    field :is_system, :boolean, default: true

    has_many :user_roles, Pip.Accounts.UserRole

    timestamps()
  end

  def changeset(role, attrs) do
    role
    |> cast(attrs, [:slug, :name, :description, :is_system])
    |> validate_required([:slug, :name])
    |> validate_inclusion(:slug, @valid_slugs)
    |> unique_constraint(:slug)
  end

  @doc "Returns all valid role slugs."
  def valid_slugs, do: @valid_slugs
end
