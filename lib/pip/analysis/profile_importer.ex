defmodule Pip.Analysis.ProfileImporter do
  @moduledoc """
  Imports AI analysis worker results into ProductResearch profile sections.
  Bridges the automated analysis pipeline to the decision engine.
  """

  require Logger

  alias Pip.Repo
  alias Pip.ProductResearch
  alias Pip.Analysis.AnalysisRun

  @doc "Imports all worker results from a run into a product's profile."
  def import_from_run(%AnalysisRun{} = run, product_id, user_id) do
    run = Repo.preload(run, [:worker_results, :report])

    {:ok, profile} = ProductResearch.get_or_create_profile(product_id, user_id)

    worker_map =
      run.worker_results
      |> Map.new(fn wr -> {wr.worker_key, wr.result_data} end)

    report = run.report

    with :ok <- upsert_basic_info(profile, worker_map, report, user_id),
         :ok <- upsert_quality(profile, worker_map, user_id),
         :ok <- upsert_pricing(profile, worker_map, report, user_id),
         :ok <- upsert_procurement(profile, worker_map, user_id),
         :ok <- upsert_storage(profile, worker_map, report, user_id),
         :ok <- upsert_packaging(profile, worker_map, user_id),
         :ok <- upsert_demand(profile, worker_map, report, user_id),
         :ok <- upsert_audience(profile, worker_map, report, user_id),
         :ok <- upsert_compliance(profile, worker_map, user_id),
         :ok <- upsert_inventory_planning(profile, user_id),
         :ok <- upsert_brand_marketing(profile, worker_map, report, user_id),
         :ok <- upsert_risk(profile, worker_map, report, user_id),
         :ok <- upsert_financials(profile, worker_map, report, user_id),
         :ok <- upsert_future_growth(profile, user_id) do
      full_profile =
        profile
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

      ProductResearch.update_completion(full_profile)
      {:ok, profile}
    end
  end

  defp upsert_basic_info(profile, workers, report, user_id) do
    identify = workers["identify_product"] || %{}

    attrs = %{
      profile_id: profile.id,
      product_category: (report && report.category) || identify["category"],
      product_subcategory: (report && report.subcategory) || identify["subcategory"],
      product_description: identify["description"] || (report && report.executive_summary),
      target_market: "Pakistan",
      origin_country: "Pakistan",
      notes: "Auto-imported from AI analysis",
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileBasicInfo, profile.id, attrs)
  end

  defp upsert_quality(profile, workers, user_id) do
    identify = workers["identify_product"] || %{}
    storage = workers["storage_analysis"] || %{}
    packaging = workers["packaging_analysis"] || %{}

    quality_standards =
      case identify["halal_status"] do
        nil -> ["Standard Quality"]
        _ -> ["Halal Certified", "Standard Quality"]
      end

    shelf_life_str = storage["shelf_life"] || "365"
    shelf_life_days = parse_int(Regex.run(~r/(\d+)/, to_string(shelf_life_str)), fn -> 365 end)

    attrs = %{
      profile_id: profile.id,
      quality_standards: quality_standards,
      certifications_held: if(identify["halal_status"] == "halal", do: ["Halal"], else: []),
      shelf_life_days: shelf_life_days,
      quality_grade: "standard",
      testing_requirements:
        (packaging["psqca_compliance_required"] && "PSQCA compliance required") || nil,
      notes: "Auto-imported from AI analysis",
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileQuality, profile.id, attrs)
  end

  defp upsert_pricing(profile, workers, report, user_id) do
    pricing = workers["pricing_analysis"] || %{}
    ecommerce = workers["ecommerce_search"] || %{}

    attrs = %{
      profile_id: profile.id,
      target_selling_price:
        decimal(
          (report && report.retail_price_avg) || pricing["retail_price_avg_pkr"] ||
            ecommerce["average_price_pkr"]
        ),
      cogs_per_unit:
        decimal((report && report.wholesale_price_low) || pricing["wholesale_price_low_pkr"]),
      currency: "PKR",
      notes: pricing["market_price_tag"] || pricing["key_findings"],
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfilePricing, profile.id, attrs)
  end

  defp upsert_procurement(profile, workers, user_id) do
    supplier = workers["supplier_discovery"] || %{}

    attrs = %{
      profile_id: profile.id,
      lead_time_days: parse_int(supplier["lead_time_days"]),
      notes: supplier["key_findings"],
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileProcurement, profile.id, attrs)
  end

  defp upsert_storage(profile, workers, report, user_id) do
    storage = workers["storage_analysis"] || %{}

    attrs = %{
      profile_id: profile.id,
      storage_conditions:
        "#{(report && report.storage_type) || storage["storage_type"]} — #{(report && report.storage_temp) || storage["storage_temp"]}, shelf life: #{(report && report.shelf_life) || storage["shelf_life"] || "—"}",
      notes: storage["key_findings"],
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileStorage, profile.id, attrs)
  end

  defp upsert_packaging(profile, workers, user_id) do
    pkg = workers["packaging_analysis"] || %{}

    most_popular = pkg["most_popular_size"]
    most_recommended = pkg["most_recommended_packaging"]

    attrs = %{
      profile_id: profile.id,
      primary_packaging_type: most_recommended || "Standard packaging",
      labelling_requirements:
        if(pkg["urdu_labeling_required"], do: "Urdu labeling required", else: nil),
      recyclable: pkg["eco_packaging_opportunity"] == true || false,
      notes:
        pkg["key_findings"] ||
          "Auto-imported from AI analysis for #{most_popular || "standard"} packaging",
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfilePackaging, profile.id, attrs)
  end

  defp upsert_demand(profile, workers, _report, user_id) do
    demand = workers["market_demand"] || %{}
    trends = workers["google_trends"] || %{}

    attrs = %{
      profile_id: profile.id,
      demand_trend: map_trend(demand["category_growth_trajectory"] || trends["trend_direction"]),
      demand_drivers: Enum.join(demand["demand_drivers"] || [], ", "),
      seasonality_pattern: trends["seasonality"] || demand["purchase_frequency"],
      search_volume_monthly:
        parse_int(demand["monthly_search_estimate"] || trends["monthly_search_count_estimate"]),
      need_category: demand["need_type"] || identify_need(workers),
      market_size_pkr: parse_market_size_pkr(demand["market_size_pkr_crore"]),
      notes: demand["key_findings"],
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileDemand, profile.id, attrs)
  end

  defp upsert_audience(profile, workers, report, user_id) do
    customer = workers["customer_analysis"] || %{}

    attrs = %{
      profile_id: profile.id,
      lifestyle_tags: customer["lifestyle_tags"] || [],
      geographic_focus: customer["geographic_concentration"] || ["Pakistan"],
      notes: (report && report.target_audience) || customer["target_audience"],
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileTargetAudience, profile.id, attrs)
  end

  defp upsert_compliance(profile, workers, user_id) do
    identify = workers["identify_product"] || %{}

    halal_status =
      case identify["halal_status"] do
        "halal" -> :certified
        "not_halal" -> :not_certified
        _ -> :not_applicable
      end

    attrs = %{
      profile_id: profile.id,
      regulatory_approvals: (identify["regulatory_body"] && [identify["regulatory_body"]]) || [],
      halal_status: halal_status,
      import_license_required: identify["is_imported"] == true || false,
      compliance_notes:
        identify["import_requirements"] && Enum.join(identify["import_requirements"], ", "),
      notes: "Auto-imported from AI analysis",
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileCompliance, profile.id, attrs)
  end

  defp upsert_inventory_planning(profile, user_id) do
    attrs = %{
      profile_id: profile.id,
      abc_classification: :b,
      slow_moving_risk: :medium,
      notes: "Auto-imported from AI analysis",
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileInventoryPlanning, profile.id, attrs)
  end

  defp upsert_brand_marketing(profile, workers, report, user_id) do
    ai_rec = workers["ai_recommendation"] || %{}

    attrs = %{
      profile_id: profile.id,
      brand_positioning: ai_rec["brand_positioning"],
      marketing_channels: ai_rec["recommended_channels"] || ["Daraz", "Retail"],
      launch_strategy: (report && report.launch_strategy) || ai_rec["launch_approach"],
      notes: (report && report.marketing_strategy) || ai_rec["marketing_approach"],
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileBrandMarketing, profile.id, attrs)
  end

  defp upsert_risk(profile, workers, report, user_id) do
    risk = workers["risk_analysis"] || %{}

    attrs = %{
      profile_id: profile.id,
      overall_risk_level: map_risk((report && report.risk_level) || risk["overall_risk_level"]),
      mitigation_plan: risk["key_findings"] || (report && report.risk_summary),
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileRiskAnalysis, profile.id, attrs)
  end

  defp upsert_financials(profile, workers, report, user_id) do
    profit = workers["profitability_estimation"] || %{}

    attrs = %{
      profile_id: profile.id,
      gross_margin_pct:
        decimal(
          (report && report.estimated_gross_margin) || profit["estimated_gross_margin_percent"]
        ),
      roi_pct: decimal((report && report.estimated_roi) || profit["estimated_roi_percent"]),
      notes: profit["key_findings"],
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileFinancials, profile.id, attrs)
  end

  defp upsert_future_growth(profile, user_id) do
    attrs = %{
      profile_id: profile.id,
      expansion_markets: ["Pakistan"],
      growth_strategy: "Expand based on demand analysis",
      notes: "Auto-imported from AI analysis",
      saved_by: user_id
    }

    upsert_section(Pip.ProductResearch.ProfileFutureGrowth, profile.id, attrs)
  end

  defp upsert_section(schema, profile_id, attrs) do
    case Repo.get_by(schema, profile_id: profile_id) do
      nil ->
        struct(schema)
        |> schema.changeset(attrs)
        |> Repo.insert()

      existing ->
        existing
        |> schema.changeset(attrs)
        |> Repo.update()
    end
    |> case do
      {:ok, _} -> :ok
      {:error, cs} -> {:error, cs}
    end
  end

  defp parse_int(nil, _fallback_fn), do: nil
  defp parse_int(n, _fallback_fn) when is_integer(n), do: n
  defp parse_int(n, _fallback_fn) when is_float(n), do: round(n)

  defp parse_int(s, fallback_fn) when is_binary(s) do
    case Regex.run(~r/(\d+)/, s) do
      [_, digits] -> String.to_integer(digits)
      nil -> fallback_fn.()
    end
  end

  defp parse_int(_, fallback_fn), do: fallback_fn.()
  defp parse_int(nil), do: nil
  defp parse_int(n) when is_integer(n), do: n
  defp parse_int(n) when is_float(n), do: round(n)

  defp parse_int(s) when is_binary(s) do
    case Integer.parse(s) do
      {n, _} -> n
      :error -> nil
    end
  end

  defp parse_int(_), do: nil

  defp parse_market_size_pkr(nil), do: nil

  defp parse_market_size_pkr(crore) when is_binary(crore) do
    case Regex.run(~r/([\d.]+)/, crore) do
      [_, n] -> Decimal.mult(Decimal.new(n), Decimal.new(10_000_000))
      _ -> nil
    end
  end

  defp decimal(nil), do: nil
  defp decimal(%Decimal{} = d), do: d
  defp decimal(n) when is_number(n), do: Decimal.new("#{n}")

  defp decimal(n) when is_binary(n) do
    case Decimal.parse(n) do
      {d, ""} -> d
      _ -> nil
    end
  end

  defp map_trend("accelerating"), do: :growing
  defp map_trend("growing"), do: :growing
  defp map_trend("increasing"), do: :growing
  defp map_trend("declining"), do: :declining
  defp map_trend("slowing"), do: :declining
  defp map_trend(_), do: :stable

  defp map_risk("low"), do: :low
  defp map_risk("medium"), do: :medium
  defp map_risk("high"), do: :high
  defp map_risk("very_high"), do: :critical
  defp map_risk(_), do: :medium

  defp identify_need(workers) do
    get_in(workers, ["identify_product", "need_type"])
  end
end
