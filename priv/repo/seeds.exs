# ============================================================================
# priv/repo/seeds.exs — Product Intelligence Platform seed data
#
# Run with:  mix run priv/repo/seeds.exs
#
# All inserts are IDEMPOTENT — safe to run multiple times.
# Uses on_conflict: :nothing so existing rows are skipped.
# ============================================================================

alias Pip.Repo

alias Pip.Accounts.{Role, User, UserRole}
alias Pip.Catalog.{Country, Certification, UnitOfMeasure, ProductCategory, Tag}
alias Pip.DecisionEngine.ScoreWeightConfig

IO.puts("\n=== PIP Seed Data ===\n")

# ── 1. ROLES ─────────────────────────────────────────────────────────────────
IO.puts("→ Seeding roles...")

roles_data = [
  %{
    slug: "super_admin",
    name: "Super Admin",
    description: "Full unrestricted platform access",
    is_system: true
  },
  %{
    slug: "admin",
    name: "Admin",
    description: "Platform configuration and user management",
    is_system: true
  },
  %{
    slug: "product_manager",
    name: "Product Manager",
    description: "Owns the product lifecycle from draft to approval",
    is_system: true
  },
  %{
    slug: "researcher",
    name: "Researcher",
    description: "Fills and maintains product profile sections",
    is_system: true
  },
  %{
    slug: "analyst",
    name: "Analyst",
    description: "Reads all data and generates reports",
    is_system: true
  },
  %{
    slug: "approver_l1",
    name: "Approver L1",
    description: "Department head — first approval stage",
    is_system: true
  },
  %{
    slug: "approver_l2",
    name: "Approver L2",
    description: "Senior management — second approval stage",
    is_system: true
  },
  %{
    slug: "approver_l3",
    name: "Approver L3",
    description: "C-level — final approval stage",
    is_system: true
  },
  %{
    slug: "erp_operator",
    name: "ERP Operator",
    description: "Triggers ERPNext synchronisation for approved items",
    is_system: true
  },
  %{
    slug: "supplier_manager",
    name: "Supplier Manager",
    description: "Manages supplier relationships and data",
    is_system: true
  },
  %{
    slug: "viewer",
    name: "Viewer",
    description: "Read-only access to the platform",
    is_system: true
  }
]

Enum.each(roles_data, fn attrs ->
  %Role{}
  |> Role.changeset(attrs)
  |> Repo.insert!(on_conflict: :nothing, conflict_target: :slug)
end)

role_count = Repo.aggregate(Role, :count)
IO.puts("   ✓ #{role_count} roles in database")

# ── 2. ADMIN USER ─────────────────────────────────────────────────────────────
IO.puts("→ Seeding admin user...")

admin_email = System.get_env("ADMIN_EMAIL", "admin@pip.local")
admin_password = System.get_env("ADMIN_PASSWORD", "Admin@pip123456")
admin_name = System.get_env("ADMIN_NAME", "Platform Admin")

admin_user =
  case Repo.get_by(User, email: admin_email) do
    nil ->
      %User{}
      |> User.registration_changeset(
        %{
          email: admin_email,
          password: admin_password,
          full_name: admin_name
        },
        hash_password: true
      )
      |> Ecto.Changeset.put_change(:status, :active)
      |> Repo.insert!()

    existing ->
      existing
  end

# Assign super_admin role to admin user
super_admin_role = Repo.get_by!(Role, slug: "super_admin")

unless Repo.get_by(UserRole, user_id: admin_user.id, role_id: super_admin_role.id) do
  %UserRole{}
  |> Ecto.Changeset.cast(%{user_id: admin_user.id, role_id: super_admin_role.id}, [
    :user_id,
    :role_id
  ])
  |> Repo.insert!(on_conflict: :nothing, conflict_target: [:user_id, :role_id])
end

IO.puts("   ✓ Admin user: #{admin_email}")

# ── 3. COUNTRIES (ISO 3166-1 alpha-2) ─────────────────────────────────────────
IO.puts("→ Seeding countries...")

countries_data = [
  # Middle East & North Africa
  %{code: "SA", name: "Saudi Arabia", name_ar: "المملكة العربية السعودية", region: "Middle East"},
  %{
    code: "AE",
    name: "United Arab Emirates",
    name_ar: "الإمارات العربية المتحدة",
    region: "Middle East"
  },
  %{code: "KW", name: "Kuwait", name_ar: "الكويت", region: "Middle East"},
  %{code: "QA", name: "Qatar", name_ar: "قطر", region: "Middle East"},
  %{code: "BH", name: "Bahrain", name_ar: "البحرين", region: "Middle East"},
  %{code: "OM", name: "Oman", name_ar: "عُمان", region: "Middle East"},
  %{code: "JO", name: "Jordan", name_ar: "الأردن", region: "Middle East"},
  %{code: "LB", name: "Lebanon", name_ar: "لبنان", region: "Middle East"},
  %{code: "IQ", name: "Iraq", name_ar: "العراق", region: "Middle East"},
  %{code: "SY", name: "Syria", name_ar: "سوريا", region: "Middle East"},
  %{code: "YE", name: "Yemen", name_ar: "اليمن", region: "Middle East"},
  %{code: "PS", name: "Palestine", name_ar: "فلسطين", region: "Middle East"},
  %{code: "EG", name: "Egypt", name_ar: "مصر", region: "North Africa"},
  %{code: "LY", name: "Libya", name_ar: "ليبيا", region: "North Africa"},
  %{code: "TN", name: "Tunisia", name_ar: "تونس", region: "North Africa"},
  %{code: "DZ", name: "Algeria", name_ar: "الجزائر", region: "North Africa"},
  %{code: "MA", name: "Morocco", name_ar: "المغرب", region: "North Africa"},
  %{code: "SD", name: "Sudan", name_ar: "السودان", region: "North Africa"},
  # South & Southeast Asia
  %{code: "PK", name: "Pakistan", name_ar: "باكستان", region: "South Asia"},
  %{code: "IN", name: "India", name_ar: "الهند", region: "South Asia"},
  %{code: "BD", name: "Bangladesh", name_ar: "بنغلاديش", region: "South Asia"},
  %{code: "LK", name: "Sri Lanka", name_ar: "سريلانكا", region: "South Asia"},
  %{code: "NP", name: "Nepal", name_ar: "نيبال", region: "South Asia"},
  %{code: "ID", name: "Indonesia", name_ar: "إندونيسيا", region: "Southeast Asia"},
  %{code: "MY", name: "Malaysia", name_ar: "ماليزيا", region: "Southeast Asia"},
  %{code: "TH", name: "Thailand", name_ar: "تايلاند", region: "Southeast Asia"},
  %{code: "PH", name: "Philippines", name_ar: "الفلبين", region: "Southeast Asia"},
  %{code: "VN", name: "Vietnam", name_ar: "فيتنام", region: "Southeast Asia"},
  %{code: "SG", name: "Singapore", name_ar: "سنغافورة", region: "Southeast Asia"},
  # East Asia
  %{code: "CN", name: "China", name_ar: "الصين", region: "East Asia"},
  %{code: "JP", name: "Japan", name_ar: "اليابان", region: "East Asia"},
  %{code: "KR", name: "South Korea", name_ar: "كوريا الجنوبية", region: "East Asia"},
  %{code: "TW", name: "Taiwan", name_ar: "تايوان", region: "East Asia"},
  %{code: "HK", name: "Hong Kong", name_ar: "هونغ كونغ", region: "East Asia"},
  # Europe
  %{code: "DE", name: "Germany", name_ar: "ألمانيا", region: "Europe"},
  %{code: "FR", name: "France", name_ar: "فرنسا", region: "Europe"},
  %{code: "GB", name: "United Kingdom", name_ar: "المملكة المتحدة", region: "Europe"},
  %{code: "IT", name: "Italy", name_ar: "إيطاليا", region: "Europe"},
  %{code: "ES", name: "Spain", name_ar: "إسبانيا", region: "Europe"},
  %{code: "NL", name: "Netherlands", name_ar: "هولندا", region: "Europe"},
  %{code: "BE", name: "Belgium", name_ar: "بلجيكا", region: "Europe"},
  %{code: "PL", name: "Poland", name_ar: "بولندا", region: "Europe"},
  %{code: "SE", name: "Sweden", name_ar: "السويد", region: "Europe"},
  %{code: "CH", name: "Switzerland", name_ar: "سويسرا", region: "Europe"},
  %{code: "TR", name: "Turkey", name_ar: "تركيا", region: "Europe"},
  %{code: "GR", name: "Greece", name_ar: "اليونان", region: "Europe"},
  # Americas
  %{code: "US", name: "United States", name_ar: "الولايات المتحدة", region: "Americas"},
  %{code: "CA", name: "Canada", name_ar: "كندا", region: "Americas"},
  %{code: "MX", name: "Mexico", name_ar: "المكسيك", region: "Americas"},
  %{code: "BR", name: "Brazil", name_ar: "البرازيل", region: "Americas"},
  %{code: "AR", name: "Argentina", name_ar: "الأرجنتين", region: "Americas"},
  # Africa (Sub-Saharan)
  %{code: "NG", name: "Nigeria", name_ar: "نيجيريا", region: "Sub-Saharan Africa"},
  %{code: "KE", name: "Kenya", name_ar: "كينيا", region: "Sub-Saharan Africa"},
  %{code: "ET", name: "Ethiopia", name_ar: "إثيوبيا", region: "Sub-Saharan Africa"},
  %{code: "GH", name: "Ghana", name_ar: "غانا", region: "Sub-Saharan Africa"},
  %{code: "ZA", name: "South Africa", name_ar: "جنوب أفريقيا", region: "Sub-Saharan Africa"},
  %{code: "TZ", name: "Tanzania", name_ar: "تنزانيا", region: "Sub-Saharan Africa"},
  # Oceania
  %{code: "AU", name: "Australia", name_ar: "أستراليا", region: "Oceania"},
  %{code: "NZ", name: "New Zealand", name_ar: "نيوزيلندا", region: "Oceania"}
]

Enum.each(countries_data, fn attrs ->
  %Country{}
  |> Country.changeset(attrs)
  |> Repo.insert!(on_conflict: :nothing, conflict_target: :code)
end)

country_count = Repo.aggregate(Country, :count)
IO.puts("   ✓ #{country_count} countries in database")

# ── 4. CERTIFICATIONS ─────────────────────────────────────────────────────────
IO.puts("→ Seeding certifications...")

certs_data = [
  %{
    code: "HALAL",
    name: "Halal",
    issuing_body: "Various Halal Certification Bodies",
    description: "Products permissible under Islamic law"
  },
  %{
    code: "ORGANIC",
    name: "Organic",
    issuing_body: "Various National Bodies",
    description: "Produced using organic farming methods"
  },
  %{
    code: "ISO9001",
    name: "ISO 9001",
    issuing_body: "ISO / Accredited Certifiers",
    description: "Quality management systems standard"
  },
  %{
    code: "ISO22000",
    name: "ISO 22000",
    issuing_body: "ISO / Accredited Certifiers",
    description: "Food safety management systems"
  },
  %{
    code: "HACCP",
    name: "HACCP",
    issuing_body: "Various National Bodies",
    description: "Hazard Analysis Critical Control Points"
  },
  %{
    code: "FDA",
    name: "FDA Approved",
    issuing_body: "US Food and Drug Administration",
    description: "Approved by the US FDA for sale"
  },
  %{
    code: "CE",
    name: "CE Mark",
    issuing_body: "European Commission",
    description: "Conformity with EU health, safety, environmental standards"
  },
  %{
    code: "BRCGS",
    name: "BRCGS",
    issuing_body: "BRCGS (Brand Reputation Compliance)",
    description: "Global standard for food safety"
  },
  %{
    code: "IFS",
    name: "IFS Food",
    issuing_body: "IFS Management GmbH",
    description: "International Featured Standards for food"
  },
  %{
    code: "FAIRTRADE",
    name: "Fairtrade",
    issuing_body: "Fairtrade International",
    description: "Ethical trade and fair pricing for producers"
  },
  %{
    code: "RAINFOREST",
    name: "Rainforest Alliance",
    issuing_body: "Rainforest Alliance",
    description: "Sustainable farming and biodiversity"
  },
  %{
    code: "USDA_ORG",
    name: "USDA Organic",
    issuing_body: "US Department of Agriculture",
    description: "USDA certified organic"
  },
  %{
    code: "NON_GMO",
    name: "Non-GMO Project",
    issuing_body: "Non-GMO Project",
    description: "Verified non-genetically modified"
  },
  %{
    code: "VEGAN",
    name: "Vegan Certified",
    issuing_body: "Vegan Society / Various",
    description: "Contains no animal products"
  },
  %{
    code: "VEGETARIAN",
    name: "Vegetarian Certified",
    issuing_body: "Vegetarian Society / Various",
    description: "Contains no meat products"
  },
  %{
    code: "KOSHER",
    name: "Kosher",
    issuing_body: "Various Kosher Certification Bodies",
    description: "Complies with Jewish dietary laws"
  },
  %{
    code: "GMP",
    name: "Good Manufacturing Practice",
    issuing_body: "Various National Bodies",
    description: "Pharmaceutical-grade manufacturing standards"
  },
  %{
    code: "SA8000",
    name: "SA8000",
    issuing_body: "Social Accountability International",
    description: "Social accountability and labour standards"
  }
]

Enum.each(certs_data, fn attrs ->
  %Certification{}
  |> Certification.changeset(attrs)
  |> Repo.insert!(on_conflict: :nothing, conflict_target: :code)
end)

cert_count = Repo.aggregate(Certification, :count)
IO.puts("   ✓ #{cert_count} certifications in database")

# ── 5. UNITS OF MEASURE ───────────────────────────────────────────────────────
IO.puts("→ Seeding units of measure...")

uoms_data = [
  # Weight
  %{symbol: "kg", name: "Kilogram", unit_type: :weight},
  %{symbol: "g", name: "Gram", unit_type: :weight},
  %{symbol: "mg", name: "Milligram", unit_type: :weight},
  %{symbol: "t", name: "Metric Ton", unit_type: :weight},
  %{symbol: "lb", name: "Pound", unit_type: :weight},
  %{symbol: "oz", name: "Ounce", unit_type: :weight},
  # Volume
  %{symbol: "L", name: "Litre", unit_type: :volume},
  %{symbol: "mL", name: "Millilitre", unit_type: :volume},
  %{symbol: "fl oz", name: "Fluid Ounce", unit_type: :volume},
  %{symbol: "gal", name: "Gallon", unit_type: :volume},
  # Count / Packaging
  %{symbol: "pcs", name: "Pieces", unit_type: :count},
  %{symbol: "box", name: "Box", unit_type: :count},
  %{symbol: "carton", name: "Carton", unit_type: :count},
  %{symbol: "pallet", name: "Pallet", unit_type: :count},
  %{symbol: "pack", name: "Pack", unit_type: :count},
  %{symbol: "dozen", name: "Dozen", unit_type: :count},
  %{symbol: "pair", name: "Pair", unit_type: :count},
  # Length
  %{symbol: "m", name: "Metre", unit_type: :length},
  %{symbol: "cm", name: "Centimetre", unit_type: :length},
  %{symbol: "mm", name: "Millimetre", unit_type: :length},
  %{symbol: "ft", name: "Foot", unit_type: :length},
  %{symbol: "in", name: "Inch", unit_type: :length},
  # Area
  %{symbol: "m2", name: "Square Metre", unit_type: :area},
  %{symbol: "ft2", name: "Square Foot", unit_type: :area}
]

Enum.each(uoms_data, fn attrs ->
  %UnitOfMeasure{}
  |> UnitOfMeasure.changeset(attrs)
  |> Repo.insert!(on_conflict: :nothing, conflict_target: :symbol)
end)

uom_count = Repo.aggregate(UnitOfMeasure, :count)
IO.puts("   ✓ #{uom_count} units of measure in database")

# ── 6. PRODUCT CATEGORIES ─────────────────────────────────────────────────────
IO.puts("→ Seeding product categories...")

alias Pip.Catalog.ProductCategory

# Helper: upsert a category and return its id
upsert_category = fn attrs ->
  case Repo.get_by(ProductCategory, slug: attrs.slug) do
    nil ->
      %ProductCategory{}
      |> ProductCategory.changeset(attrs)
      |> Repo.insert!()

    existing ->
      existing
  end
end

# Level 1 — Top-level categories
food_bev =
  upsert_category.(%{name: "Food & Beverage", slug: "food-beverage", level: 1, sort_order: 1})

personal =
  upsert_category.(%{name: "Personal Care", slug: "personal-care", level: 1, sort_order: 2})

household =
  upsert_category.(%{
    name: "Household & Cleaning",
    slug: "household-cleaning",
    level: 1,
    sort_order: 3
  })

health =
  upsert_category.(%{name: "Health & Wellness", slug: "health-wellness", level: 1, sort_order: 4})

baby = upsert_category.(%{name: "Baby & Toddler", slug: "baby-toddler", level: 1, sort_order: 5})

electronics =
  upsert_category.(%{name: "Electronics", slug: "electronics", level: 1, sort_order: 6})

stationery =
  upsert_category.(%{
    name: "Stationery & Office",
    slug: "stationery-office",
    level: 1,
    sort_order: 7
  })

sports =
  upsert_category.(%{name: "Sports & Outdoors", slug: "sports-outdoors", level: 1, sort_order: 8})

# Level 2 — Food & Beverage sub-categories
upsert_category.(%{
  name: "Dairy & Eggs",
  slug: "dairy-eggs",
  level: 2,
  sort_order: 1,
  parent_id: food_bev.id
})

upsert_category.(%{
  name: "Bakery & Bread",
  slug: "bakery-bread",
  level: 2,
  sort_order: 2,
  parent_id: food_bev.id
})

upsert_category.(%{
  name: "Snacks & Confectionery",
  slug: "snacks-confectionery",
  level: 2,
  sort_order: 3,
  parent_id: food_bev.id
})

upsert_category.(%{
  name: "Beverages",
  slug: "beverages",
  level: 2,
  sort_order: 4,
  parent_id: food_bev.id
})

upsert_category.(%{
  name: "Frozen Foods",
  slug: "frozen-foods",
  level: 2,
  sort_order: 5,
  parent_id: food_bev.id
})

upsert_category.(%{
  name: "Canned & Preserved",
  slug: "canned-preserved",
  level: 2,
  sort_order: 6,
  parent_id: food_bev.id
})

upsert_category.(%{
  name: "Condiments & Sauces",
  slug: "condiments-sauces",
  level: 2,
  sort_order: 7,
  parent_id: food_bev.id
})

upsert_category.(%{
  name: "Oils & Fats",
  slug: "oils-fats",
  level: 2,
  sort_order: 8,
  parent_id: food_bev.id
})

upsert_category.(%{
  name: "Grains & Pulses",
  slug: "grains-pulses",
  level: 2,
  sort_order: 9,
  parent_id: food_bev.id
})

upsert_category.(%{
  name: "Meat & Poultry",
  slug: "meat-poultry",
  level: 2,
  sort_order: 10,
  parent_id: food_bev.id
})

# Level 2 — Personal Care sub-categories
upsert_category.(%{
  name: "Skincare",
  slug: "skincare",
  level: 2,
  sort_order: 1,
  parent_id: personal.id
})

upsert_category.(%{
  name: "Hair Care",
  slug: "hair-care",
  level: 2,
  sort_order: 2,
  parent_id: personal.id
})

upsert_category.(%{
  name: "Oral Care",
  slug: "oral-care",
  level: 2,
  sort_order: 3,
  parent_id: personal.id
})

upsert_category.(%{
  name: "Fragrances",
  slug: "fragrances",
  level: 2,
  sort_order: 4,
  parent_id: personal.id
})

upsert_category.(%{
  name: "Men's Grooming",
  slug: "mens-grooming",
  level: 2,
  sort_order: 5,
  parent_id: personal.id
})

# Level 2 — Household
upsert_category.(%{
  name: "Cleaning Products",
  slug: "cleaning-products",
  level: 2,
  sort_order: 1,
  parent_id: household.id
})

upsert_category.(%{
  name: "Laundry",
  slug: "laundry",
  level: 2,
  sort_order: 2,
  parent_id: household.id
})

upsert_category.(%{
  name: "Kitchen & Cookware",
  slug: "kitchen-cookware",
  level: 2,
  sort_order: 3,
  parent_id: household.id
})

upsert_category.(%{
  name: "Air Fresheners",
  slug: "air-fresheners",
  level: 2,
  sort_order: 4,
  parent_id: household.id
})

# Level 2 — Health
upsert_category.(%{
  name: "Vitamins & Supplements",
  slug: "vitamins-supplements",
  level: 2,
  sort_order: 1,
  parent_id: health.id
})

upsert_category.(%{
  name: "First Aid",
  slug: "first-aid",
  level: 2,
  sort_order: 2,
  parent_id: health.id
})

upsert_category.(%{
  name: "Medical Devices",
  slug: "medical-devices",
  level: 2,
  sort_order: 3,
  parent_id: health.id
})

# Level 2 — Baby
upsert_category.(%{
  name: "Baby Food",
  slug: "baby-food",
  level: 2,
  sort_order: 1,
  parent_id: baby.id
})

upsert_category.(%{
  name: "Diapers & Wipes",
  slug: "diapers-wipes",
  level: 2,
  sort_order: 2,
  parent_id: baby.id
})

upsert_category.(%{
  name: "Baby Skincare",
  slug: "baby-skincare",
  level: 2,
  sort_order: 3,
  parent_id: baby.id
})

_electronics = electronics
_stationery = stationery
_sports = sports

cat_count = Repo.aggregate(ProductCategory, :count)
IO.puts("   ✓ #{cat_count} product categories in database")

# ── 7. TAGS ───────────────────────────────────────────────────────────────────
IO.puts("→ Seeding product tags...")

tags_data = [
  %{name: "New Launch", color: "#10b981"},
  %{name: "High Margin", color: "#6366f1"},
  %{name: "Fast Moving", color: "#f59e0b"},
  %{name: "Seasonal", color: "#ec4899"},
  %{name: "Premium", color: "#8b5cf6"},
  %{name: "Budget", color: "#64748b"},
  %{name: "Import", color: "#0ea5e9"},
  %{name: "Local", color: "#22c55e"},
  %{name: "Trending", color: "#ef4444"},
  %{name: "Clearance", color: "#f97316"},
  %{name: "Relaunch", color: "#a855f7"},
  %{name: "Halal Certified", color: "#14b8a6"},
  %{name: "Organic", color: "#84cc16"},
  %{name: "Private Label", color: "#6b7280"}
]

Enum.each(tags_data, fn attrs ->
  slug = Slug.slugify(attrs.name)

  unless Repo.get_by(Tag, slug: slug) do
    %Tag{}
    |> Tag.changeset(attrs)
    |> Repo.insert!(on_conflict: :nothing, conflict_target: :slug)
  end
end)

tag_count = Repo.aggregate(Tag, :count)
IO.puts("   ✓ #{tag_count} tags in database")

# ── 8. DEFAULT SCORE WEIGHT CONFIG ────────────────────────────────────────────
IO.puts("→ Seeding default score weight config...")

unless Repo.get_by(ScoreWeightConfig, name: "Default Balanced") do
  %ScoreWeightConfig{}
  |> ScoreWeightConfig.changeset(%{
    name: "Default Balanced",
    description:
      "Default scoring weights from Phase 1 Business Analysis. Balanced across all 11 dimensions with emphasis on market potential and financial viability.",
    is_active: true,
    market_potential: "0.15",
    financial_viability: "0.15",
    supplier_reliability: "0.12",
    regulatory_compliance: "0.12",
    profit_margin: "0.12",
    demand_confidence: "0.10",
    storage_feasibility: "0.08",
    brand_fit: "0.08",
    risk_level: "0.05",
    time_to_market: "0.02",
    sustainability: "0.01"
  })
  |> Repo.insert!()
end

IO.puts("   ✓ Default score weight config (weights sum = 1.00)")

# ── SUMMARY ───────────────────────────────────────────────────────────────────
IO.puts("""

=== Seed Complete ✓ ===

  Roles             #{Repo.aggregate(Role, :count)}
  Countries         #{Repo.aggregate(Country, :count)}
  Certifications    #{Repo.aggregate(Certification, :count)}
  Units of Measure  #{Repo.aggregate(UnitOfMeasure, :count)}
  Categories        #{Repo.aggregate(ProductCategory, :count)}
  Tags              #{Repo.aggregate(Tag, :count)}
  Score Configs     #{Repo.aggregate(ScoreWeightConfig, :count)}

  Admin login → #{admin_email}
  (password set via ADMIN_PASSWORD env var or default)

""")
