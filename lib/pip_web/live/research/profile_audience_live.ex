defmodule PipWeb.Live.Research.ProfileAudienceLive do
  @moduledoc "Profile section — Target Audience."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :target_audience,
    label: "Target Audience",
    schema: Pip.ProductResearch.ProfileTargetAudience,
    prev: "/demand",
    next: "/compliance"
end
