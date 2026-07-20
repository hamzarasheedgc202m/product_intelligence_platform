defmodule Pip.ProductResearch do
  @moduledoc """
  The ProductResearch context.

  Manages the 27-section product profiling system. Every section is stored
  in its own table for performance and independent saving.

  ## Profile Sections (from Phase 1 Business Analysis)
  1. Basic Information         9.  Inventory & Planning
  2. Quality Standards        10.  Compliance & Regulations
  3. Pricing & Costing        11.  Brand & Marketing
  4. Procurement Details      12.  Risk Analysis
  5. Storage Requirements     13.  Financial Projections
  6. Packaging Details        14.  Future Growth
  7. Demand Analysis          15.  Custom Sections (JSONB)
  8. Target Audience
  """

  import Ecto.Query, warn: false

  alias Pip.Repo

  alias Pip.ProductResearch.{
    ProductProfile,
    ProfileVersion,
    ProfileBasicInfo,
    ProfileQuality,
    ProfilePricing,
    ProfileProcurement,
    ProfileStorage,
    ProfilePackaging,
    ProfileDemand,
    ProfileTargetAudience,
    ProfileCompliance,
    ProfileInventoryPlanning,
    ProfileBrandMarketing,
    ProfileRiskAnalysis,
    ProfileFinancials,
    ProfileFutureGrowth
  }

  # ── Product Profiles ──────────────────────────────────────────────────────

  @doc "Gets or creates a profile for a product. Accepts user_id or User struct."
  def get_or_create_profile(product_id, user_or_id) do
    user_id = if is_binary(user_or_id), do: user_or_id, else: user_or_id.id

    case Repo.get_by(ProductProfile, product_id: product_id) do
      nil ->
        %ProductProfile{}
        |> ProductProfile.changeset(%{
          product_id: product_id,
          created_by: user_id,
          completion_percentage: 0
        })
        |> Repo.insert()

      profile ->
        {:ok, profile}
    end
  end

  @doc """
  Unified section save dispatcher — used by section LiveViews.
  After saving, updates the profile's completion percentage.
  """
  def save_section(section_key, profile_id, attrs, user_id) do
    result =
      case section_key do
        :basic_info -> save_basic_info(profile_id, attrs, user_id)
        :quality -> save_quality(profile_id, attrs, user_id)
        :pricing -> save_pricing(profile_id, attrs, user_id)
        :procurement -> save_procurement(profile_id, attrs, user_id)
        :storage -> save_storage(profile_id, attrs, user_id)
        :packaging -> save_packaging(profile_id, attrs, user_id)
        :demand -> save_demand(profile_id, attrs, user_id)
        :target_audience -> save_target_audience(profile_id, attrs, user_id)
        :compliance -> save_compliance(profile_id, attrs, user_id)
        :inventory_planning -> save_inventory_planning(profile_id, attrs, user_id)
        :brand_marketing -> save_brand_marketing(profile_id, attrs, user_id)
        :risk_analysis -> save_risk_analysis(profile_id, attrs, user_id)
        :financials -> save_financials(profile_id, attrs, user_id)
        :future_growth -> save_future_growth(profile_id, attrs, user_id)
      end

    case result do
      {:ok, _section} = ok ->
        # Reload profile with all sections to recompute completion
        profile = Repo.get!(ProductProfile, profile_id)

        full_profile =
          Repo.preload(profile, [
            :basic_info,
            :quality,
            :pricing,
            :procurement,
            :storage,
            :packaging,
            :demand,
            :target_audience,
            :compliance,
            :inventory_planning,
            :brand_marketing,
            :risk_analysis,
            :financials,
            :future_growth
          ])

        update_completion(full_profile)
        ok

      error ->
        error
    end
  end

  @doc "Gets a full profile with all sections preloaded."
  def get_profile_with_sections!(profile_id) do
    Repo.get!(ProductProfile, profile_id)
    |> Repo.preload([
      :basic_info,
      :quality,
      :pricing,
      :procurement,
      :storage,
      :packaging,
      :demand,
      :target_audience,
      :compliance,
      :inventory_planning,
      :brand_marketing,
      :risk_analysis,
      :financials,
      :future_growth
    ])
  end

  @doc "Gets a profile by product_id."
  def get_profile_by_product!(product_id) do
    Repo.get_by!(ProductProfile, product_id: product_id)
  end

  @doc "Updates the completion percentage after saving a section."
  def update_completion(%ProductProfile{} = profile) do
    percentage = calculate_completion(profile)

    profile
    |> Ecto.Changeset.change(completion_percentage: percentage)
    |> Repo.update()
  end

  # ── Section Upserts ───────────────────────────────────────────────────────
  # Each section uses upsert — create if not exists, update if exists.

  @doc "Saves the Basic Information section."
  def save_basic_info(profile_id, attrs, user_id) do
    upsert_section(ProfileBasicInfo, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Quality Standards section."
  def save_quality(profile_id, attrs, user_id) do
    upsert_section(ProfileQuality, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Pricing & Costing section."
  def save_pricing(profile_id, attrs, user_id) do
    upsert_section(ProfilePricing, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Procurement Details section."
  def save_procurement(profile_id, attrs, user_id) do
    upsert_section(ProfileProcurement, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Storage Requirements section."
  def save_storage(profile_id, attrs, user_id) do
    upsert_section(ProfileStorage, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Packaging Details section."
  def save_packaging(profile_id, attrs, user_id) do
    upsert_section(ProfilePackaging, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Demand Analysis section."
  def save_demand(profile_id, attrs, user_id) do
    upsert_section(ProfileDemand, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Target Audience section."
  def save_target_audience(profile_id, attrs, user_id) do
    upsert_section(ProfileTargetAudience, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Compliance section."
  def save_compliance(profile_id, attrs, user_id) do
    upsert_section(ProfileCompliance, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Inventory Planning section."
  def save_inventory_planning(profile_id, attrs, user_id) do
    upsert_section(ProfileInventoryPlanning, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Brand & Marketing section."
  def save_brand_marketing(profile_id, attrs, user_id) do
    upsert_section(ProfileBrandMarketing, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Risk Analysis section."
  def save_risk_analysis(profile_id, attrs, user_id) do
    upsert_section(ProfileRiskAnalysis, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Financial Projections section."
  def save_financials(profile_id, attrs, user_id) do
    upsert_section(ProfileFinancials, :profile_id, profile_id, attrs, user_id)
  end

  @doc "Saves the Future Growth section."
  def save_future_growth(profile_id, attrs, user_id) do
    upsert_section(ProfileFutureGrowth, :profile_id, profile_id, attrs, user_id)
  end

  # ── Profile Versioning ────────────────────────────────────────────────────

  @doc "Creates a version snapshot of the current profile state."
  def create_version(%ProductProfile{} = profile, user_id, reason \\ nil) do
    snapshot = build_snapshot(profile)

    %ProfileVersion{}
    |> ProfileVersion.changeset(%{
      profile_id: profile.id,
      version_number: profile.version_number + 1,
      snapshot: snapshot,
      created_by: user_id,
      reason: reason
    })
    |> Repo.insert()
  end

  @doc "Returns version history for a profile."
  def list_versions(profile_id) do
    from(v in ProfileVersion,
      where: v.profile_id == ^profile_id,
      order_by: [desc: v.version_number]
    )
    |> Repo.all()
  end

  # ── Private ───────────────────────────────────────────────────────────────

  defp upsert_section(schema, fk_field, profile_id, attrs, user_id) do
    case Repo.get_by(schema, [{fk_field, profile_id}]) do
      nil ->
        struct(schema)
        |> schema.changeset(Map.put(attrs, Atom.to_string(fk_field), profile_id))
        |> Ecto.Changeset.put_change(:saved_by, user_id)
        |> Repo.insert()

      existing ->
        existing
        |> schema.changeset(attrs)
        |> Ecto.Changeset.put_change(:saved_by, user_id)
        |> Repo.update()
    end
  end

  defp calculate_completion(%ProductProfile{} = profile) do
    sections = [
      profile.basic_info,
      profile.quality,
      profile.pricing,
      profile.procurement,
      profile.storage,
      profile.packaging,
      profile.demand,
      profile.target_audience,
      profile.compliance,
      profile.inventory_planning,
      profile.brand_marketing,
      profile.risk_analysis,
      profile.financials,
      profile.future_growth
    ]

    total = length(sections)
    filled = Enum.count(sections, &(!is_nil(&1)))
    round(filled / total * 100)
  end

  defp build_snapshot(%ProductProfile{} = profile) do
    %{
      captured_at: DateTime.utc_now(),
      profile_id: profile.id,
      version_number: profile.version_number,
      completion_percentage: profile.completion_percentage
    }
  end
end
