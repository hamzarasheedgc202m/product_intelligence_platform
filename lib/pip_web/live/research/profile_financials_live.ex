defmodule PipWeb.Live.Research.ProfileFinancialsLive do
  @moduledoc "Profile section — Financial Projections."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :financials,
    label: "Financial Projections",
    schema: Pip.ProductResearch.ProfileFinancials,
    prev: "/risk",
    next: "/growth"
end
