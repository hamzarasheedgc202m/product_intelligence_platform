defmodule PipWeb.Live.Research.ProfilePackagingLive do
  @moduledoc "Profile section — Packaging Details."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :packaging,
    label: "Packaging Details",
    schema: Pip.ProductResearch.ProfilePackaging,
    prev: "/storage",
    next: "/demand"
end
