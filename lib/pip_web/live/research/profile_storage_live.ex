defmodule PipWeb.Live.Research.ProfileStorageLive do
  @moduledoc "Profile section — Storage Requirements."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :storage,
    label: "Storage Requirements",
    schema: Pip.ProductResearch.ProfileStorage,
    prev: "/procurement",
    next: "/packaging"
end
