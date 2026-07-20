defmodule PipWeb.Live.Research.ProfileBrandingLive do
  @moduledoc "Profile section — Brand & Marketing."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :brand_marketing,
    label: "Brand & Marketing",
    schema: Pip.ProductResearch.ProfileBrandMarketing,
    prev: "/inventory",
    next: "/risk"
end
