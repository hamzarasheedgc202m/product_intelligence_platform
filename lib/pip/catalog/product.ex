defmodule Pip.Catalog.Product do
  @moduledoc """
  Product schema for the Catalog context.

  The product master record. All research, profiling, scoring,
  and approval data are stored in separate contexts and linked back here.

  ## Status Lifecycle
  `:draft` → `:under_research` → `:profiling` → `:scoring`
  → `:pending_approval` → `:approved` → `:erp_synced`
  `:rejected` | `:on_hold` | `:archived`
  """

  use Ecto.Schema
  import Ecto.Changeset

  alias Pip.Catalog.{ProductCategory, ProductVariant, ProductImage, Tag}
  alias Pip.Accounts.User

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @statuses ~w[
    draft under_research profiling scoring
    pending_approval approved erp_synced
    rejected on_hold archived
  ]a

  # Valid status transitions (from → [allowed_tos])
  @transitions %{
    draft: [:under_research, :archived],
    under_research: [:profiling, :on_hold, :archived],
    profiling: [:scoring, :under_research, :on_hold, :archived],
    scoring: [:pending_approval, :profiling, :on_hold, :archived],
    pending_approval: [:approved, :rejected, :on_hold],
    approved: [:erp_synced, :on_hold],
    erp_synced: [],
    rejected: [:draft, :archived],
    on_hold: [:under_research, :profiling, :scoring, :archived],
    archived: []
  }

  schema "products" do
    field :sku, :string
    field :slug, :string
    field :name, :string
    field :name_ar, :string
    field :brand, :string
    field :barcode, :string
    field :description, :string
    field :description_ar, :string
    field :status, Ecto.Enum, values: @statuses, default: :draft

    field :product_type, Ecto.Enum,
      values: [:physical, :digital, :service, :bundle],
      default: :physical

    field :origin_country, :string
    field :launch_date, :date
    field :archived_at, :utc_datetime_usec
    field :erp_item_code, :string
    field :erp_synced_at, :utc_datetime_usec

    belongs_to :category, ProductCategory
    belongs_to :created_by_user, User, foreign_key: :created_by
    belongs_to :assigned_to_user, User, foreign_key: :assigned_to

    has_many :variants, ProductVariant
    has_many :images, ProductImage
    many_to_many :tags, Tag, join_through: "product_tags"

    timestamps()
  end

  @creation_fields ~w[name name_ar brand sku barcode description description_ar
                      product_type origin_country launch_date category_id]a

  @update_fields ~w[name name_ar brand barcode description description_ar
                    product_type origin_country launch_date category_id assigned_to]a

  @doc "Changeset for initial product creation."
  def creation_changeset(product, attrs) do
    product
    |> cast(attrs, @creation_fields)
    |> validate_required([:name, :category_id])
    |> validate_length(:name, min: 2, max: 200)
    |> validate_length(:sku, max: 50)
    |> unique_constraint(:sku)
    |> generate_slug()
    |> unique_constraint(:slug)
  end

  @doc "Changeset for product updates (no status changes)."
  def update_changeset(product, attrs) do
    product
    |> cast(attrs, @update_fields)
    |> validate_required([:name, :category_id])
    |> validate_length(:name, min: 2, max: 200)
    |> generate_slug()
  end

  @doc "Changeset for status transitions — validates allowed transitions."
  def status_changeset(%__MODULE__{status: current_status} = product, %{status: new_status}) do
    allowed = Map.get(@transitions, current_status, [])

    if new_status in allowed do
      product
      |> Ecto.Changeset.change(status: new_status)
    else
      product
      |> Ecto.Changeset.change()
      |> Ecto.Changeset.add_error(
        :status,
        "cannot transition from #{current_status} to #{new_status}"
      )
    end
  end

  @doc "Returns all valid statuses."
  def statuses, do: @statuses

  @doc "Returns allowed next statuses for a given current status."
  def allowed_transitions(status), do: Map.get(@transitions, status, [])

  # ── Private ─────────────────────────────────────────────────────────────

  defp generate_slug(changeset) do
    case get_change(changeset, :name) do
      nil ->
        changeset

      name ->
        base_slug = Slug.slugify(name)
        sku = get_change(changeset, :sku)

        slug =
          if sku do
            suffix = String.slice(sku, -4..-1)
            "#{base_slug}-#{suffix}"
          else
            base_slug
          end

        put_change(changeset, :slug, slug)
    end
  end
end
