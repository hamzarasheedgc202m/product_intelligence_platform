defmodule PipWeb.Live.Research.ProfileComplianceLive do
  @moduledoc "Profile section — Compliance & Regulations."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :compliance,
    label: "Compliance & Regulations",
    schema: Pip.ProductResearch.ProfileCompliance,
    prev: "/audience",
    next: "/inventory"
end
