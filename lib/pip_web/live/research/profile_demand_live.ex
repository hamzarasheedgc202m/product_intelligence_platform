defmodule PipWeb.Live.Research.ProfileDemandLive do
  @moduledoc "Profile section — Market Demand."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :demand,
    label: "Market Demand",
    schema: Pip.ProductResearch.ProfileDemand,
    prev: "/packaging",
    next: "/audience"
end
