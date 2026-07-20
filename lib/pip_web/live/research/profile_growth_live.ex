defmodule PipWeb.Live.Research.ProfileGrowthLive do
  @moduledoc "Profile section — Future Growth."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :future_growth,
    label: "Future Growth",
    schema: Pip.ProductResearch.ProfileFutureGrowth,
    prev: "/financials",
    next: nil
end
