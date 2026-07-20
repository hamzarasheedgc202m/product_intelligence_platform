defmodule PipWeb.Live.Research.ProfileRiskLive do
  @moduledoc "Profile section — Risk Analysis."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :risk_analysis,
    label: "Risk Analysis",
    schema: Pip.ProductResearch.ProfileRiskAnalysis,
    prev: "/branding",
    next: "/financials"
end
