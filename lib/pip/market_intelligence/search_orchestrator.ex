defmodule Pip.MarketIntelligence.SearchOrchestrator do
  @moduledoc """
  Enterprise search orchestration for the Product Intelligence Platform.

  This module builds an intelligent search plan for a product by generating
  a large keyword set, identifying high-value data sources, and structuring
  the research workflow so the platform can gather evidence from many
  Pakistani and international channels without manual profiling.
  """

  @type source_plan :: %{
          source: String.t(),
          priority: integer(),
          description: String.t(),
          country: String.t(),
          source_type: String.t()
        }

  @type search_plan :: %{
          product_name: String.t(),
          keywords: [String.t()],
          sources: [source_plan()],
          research_depth: String.t(),
          search_goals: %{
            target_products: integer(),
            target_results: integer(),
            target_websites: integer(),
            no_hard_limit: boolean()
          },
          search_strategy: [String.t()]
        }

  @spec build_search_plan(String.t()) :: search_plan()
  def build_search_plan(product_name) when is_binary(product_name) do
    normalized = String.trim(product_name)
    base_terms = normalize_terms(normalized)

    keywords = generate_keywords(base_terms)
    sources = build_sources()

    %{
      product_name: normalized,
      keywords: keywords,
      sources: sources,
      research_depth: "very_deep",
      search_goals: %{
        target_products: 500,
        target_results: 1000,
        target_websites: 100,
        no_hard_limit: true
      },
      search_strategy: [
        "broad",
        "medium",
        "deep",
        "very_deep",
        "historical",
        "competitors",
        "suppliers",
        "manufacturers",
        "marketplaces",
        "reviews",
        "articles",
        "news",
        "social_media"
      ]
    }
  end

  defp normalize_terms(product_name) do
    product_name
    |> String.downcase()
    |> String.replace(~r/[^a-z0-9\s]/u, " ")
    |> String.trim()
    |> String.split(~r/\s+/)
    |> Enum.reject(&(&1 == ""))
  end

  defp generate_keywords(base_terms) do
    singular = Enum.join(base_terms, " ")
    plural = pluralize(base_terms)
    singular_without_last = drop_last_term(base_terms)

    core_terms = [
      singular,
      plural,
      "#{singular} pakistan",
      "#{plural} pakistan",
      "#{singular} price pakistan",
      "#{plural} price pakistan",
      "#{singular} wholesale pakistan",
      "#{plural} wholesale pakistan",
      "#{singular} supplier pakistan",
      "#{plural} supplier pakistan",
      "#{singular} importer pakistan",
      "#{plural} importer pakistan",
      "#{singular} distributor pakistan",
      "#{plural} distributor pakistan",
      "#{singular} manufacturer pakistan",
      "#{plural} manufacturer pakistan",
      "organic #{singular} pakistan",
      "organic #{plural} pakistan",
      "bulk #{singular} pakistan",
      "bulk #{plural} pakistan",
      "buy #{singular} pakistan",
      "buy #{plural} pakistan",
      "best #{singular} pakistan",
      "best #{plural} pakistan",
      "#{singular} karachi",
      "#{plural} karachi",
      "#{singular} lahore",
      "#{plural} lahore",
      "#{singular} islamabad",
      "#{plural} islamabad"
    ]

    market_terms = [
      "#{singular} demand pakistan",
      "#{plural} demand pakistan",
      "#{singular} market pakistan",
      "#{plural} market pakistan",
      "#{singular} competitors pakistan",
      "#{plural} competitors pakistan",
      "#{singular} reviews pakistan",
      "#{plural} reviews pakistan",
      "#{singular} trends pakistan",
      "#{plural} trends pakistan",
      "#{singular} market size pakistan",
      "#{plural} market size pakistan",
      "#{singular} trade pakistan",
      "#{plural} trade pakistan"
    ]

    retail_terms = [
      "#{singular} daraz pakistan",
      "#{plural} daraz pakistan",
      "#{singular} metro pakistan",
      "#{plural} metro pakistan",
      "#{singular} naheed pakistan",
      "#{plural} naheed pakistan",
      "#{singular} carrefour pakistan",
      "#{plural} carrefour pakistan",
      "#{singular} imtiaz pakistan",
      "#{plural} imtiaz pakistan",
      "#{singular} hummart pakistan",
      "#{plural} hummart pakistan",
      "#{singular} facebook shop pakistan",
      "#{plural} facebook shop pakistan",
      "#{singular} instagram shop pakistan",
      "#{plural} instagram shop pakistan"
    ]

    supplier_terms = [
      "#{singular} wholesaler pakistan",
      "#{plural} wholesaler pakistan",
      "#{singular} export pakistan",
      "#{plural} export pakistan",
      "#{singular} import pakistan",
      "#{plural} import pakistan",
      "#{singular} company pakistan",
      "#{plural} company pakistan",
      "#{singular} distributor pakistan",
      "#{plural} distributor pakistan",
      "#{singular} manufacturer pakistan",
      "#{plural} manufacturer pakistan"
    ]

    alternate_forms = build_alternate_forms(base_terms)

    category_terms = [
      "#{singular_without_last} seed pakistan",
      "#{singular_without_last} seeds pakistan",
      "#{singular_without_last} product pakistan",
      "#{singular_without_last} food pakistan",
      "#{singular_without_last} brand pakistan"
    ]

    [singular, plural]
    |> Kernel.++(core_terms)
    |> Kernel.++(market_terms)
    |> Kernel.++(retail_terms)
    |> Kernel.++(supplier_terms)
    |> Kernel.++(alternate_forms)
    |> Kernel.++(category_terms)
    |> Enum.uniq()
    |> Enum.take(80)
  end

  defp build_alternate_forms(base_terms) do
    base = Enum.join(base_terms, " ")

    variants = [
      base |> String.replace("seeds", "seed"),
      base |> String.replace("seed", "seeds"),
      base |> String.replace("nuts", "nut"),
      base |> String.replace("powder", "powder"),
      base |> String.replace("oil", "oil")
    ]

    Enum.flat_map(variants, fn term ->
      [
        "#{term} pakistan",
        "#{term} price pakistan",
        "#{term} supplier pakistan",
        "#{term} wholesale pakistan",
        "#{term} importer pakistan",
        "#{term} manufacturer pakistan"
      ]
    end)
    |> Enum.reject(&(&1 == ""))
    |> Enum.uniq()
  end

  defp pluralize(base_terms) do
    case Enum.at(base_terms, -1) do
      nil ->
        ""

      last ->
        if String.ends_with?(last, "s"), do: last, else: last <> "s"
    end
  end

  defp drop_last_term(base_terms) do
    base_terms
    |> Enum.drop(-1)
    |> Enum.join(" ")
    |> String.trim()
  end

  defp build_sources do
    [
      %{
        source: "google_pakistan",
        priority: 1,
        description: "Google Pakistan organic search",
        country: "PK",
        source_type: "search_engine"
      },
      %{
        source: "google_shopping",
        priority: 1,
        description: "Google Shopping listings",
        country: "PK",
        source_type: "shopping"
      },
      %{
        source: "bing_search",
        priority: 2,
        description: "Bing search engine results",
        country: "PK",
        source_type: "search_engine"
      },
      %{
        source: "pakistani_manufacturer_websites",
        priority: 1,
        description: "Manufacturer websites",
        country: "PK",
        source_type: "manufacturer"
      },
      %{
        source: "pakistani_importers",
        priority: 1,
        description: "Importer and trade websites",
        country: "PK",
        source_type: "importer"
      },
      %{
        source: "pakistani_distributors",
        priority: 1,
        description: "Distributor and wholesale networks",
        country: "PK",
        source_type: "distributor"
      },
      %{
        source: "pakistani_organic_stores",
        priority: 1,
        description: "Organic stores and wellness retailers",
        country: "PK",
        source_type: "retail"
      },
      %{
        source: "pakistani_grocery_stores",
        priority: 1,
        description: "Grocery and supermarket stores",
        country: "PK",
        source_type: "retail"
      },
      %{
        source: "pakistani_business_directories",
        priority: 2,
        description: "Business directories and company listings",
        country: "PK",
        source_type: "directory"
      },
      %{
        source: "pakistani_agriculture_websites",
        priority: 2,
        description: "Agriculture and commodity portals",
        country: "PK",
        source_type: "industry"
      },
      %{
        source: "pakistani_food_blogs",
        priority: 2,
        description: "Food and health blogs",
        country: "PK",
        source_type: "content"
      },
      %{
        source: "pakistani_news_websites",
        priority: 2,
        description: "News and industry coverage",
        country: "PK",
        source_type: "content"
      },
      %{
        source: "wholesale_market_websites",
        priority: 2,
        description: "Wholesale marketplaces and B2B portals",
        country: "PK",
        source_type: "wholesale"
      },
      %{
        source: "local_company_websites",
        priority: 2,
        description: "Local company websites",
        country: "PK",
        source_type: "company"
      },
      %{
        source: "d_watson",
        priority: 1,
        description: "D-Watson retail search",
        country: "PK",
        source_type: "retail"
      },
      %{
        source: "metro",
        priority: 1,
        description: "Metro Pakistan retail search",
        country: "PK",
        source_type: "retail"
      },
      %{
        source: "naheed",
        priority: 1,
        description: "Naheed grocery search",
        country: "PK",
        source_type: "retail"
      },
      %{
        source: "carrefour_pakistan",
        priority: 1,
        description: "Carrefour product availability",
        country: "PK",
        source_type: "retail"
      },
      %{
        source: "imtiaz",
        priority: 1,
        description: "Imtiaz grocery search",
        country: "PK",
        source_type: "retail"
      },
      %{
        source: "hummart",
        priority: 1,
        description: "HumMart product search",
        country: "PK",
        source_type: "retail"
      },
      %{
        source: "green_valley",
        priority: 2,
        description: "Green Valley product search",
        country: "PK",
        source_type: "retail"
      },
      %{
        source: "daraz",
        priority: 2,
        description: "Pakistani marketplace listings",
        country: "PK",
        source_type: "marketplace"
      },
      %{
        source: "esajees",
        priority: 2,
        description: "Esajee's retail discovery",
        country: "PK",
        source_type: "retail"
      },
      %{
        source: "facebook_shops",
        priority: 2,
        description: "Facebook business shops",
        country: "PK",
        source_type: "social"
      },
      %{
        source: "instagram_shops",
        priority: 2,
        description: "Instagram stores and catalogs",
        country: "PK",
        source_type: "social"
      },
      %{
        source: "youtube_reviews",
        priority: 2,
        description: "YouTube review and unboxing content",
        country: "PK",
        source_type: "content"
      },
      %{
        source: "google_maps_business_listings",
        priority: 2,
        description: "Google Maps business listings",
        country: "PK",
        source_type: "directory"
      },
      %{
        source: "trade_directories",
        priority: 2,
        description: "Trade directories and business listings",
        country: "PK",
        source_type: "directory"
      },
      %{
        source: "alibaba_pakistan_suppliers",
        priority: 2,
        description: "Alibaba and supplier discovery",
        country: "PK",
        source_type: "supplier"
      },
      %{
        source: "exporters_importers",
        priority: 2,
        description: "Exporters and importers",
        country: "PK",
        source_type: "trade"
      }
    ]
  end
end
