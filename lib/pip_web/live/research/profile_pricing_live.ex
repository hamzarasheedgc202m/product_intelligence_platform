defmodule PipWeb.Live.Research.ProfilePricingLive do
  @moduledoc "Profile section — Pricing & Costing."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :pricing,
    label: "Pricing & Costing",
    schema: Pip.ProductResearch.ProfilePricing,
    prev: "/quality",
    next: "/procurement"
end
