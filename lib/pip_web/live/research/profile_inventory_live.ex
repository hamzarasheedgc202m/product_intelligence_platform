defmodule PipWeb.Live.Research.ProfileInventoryLive do
  @moduledoc "Profile section — Inventory Planning."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :inventory_planning,
    label: "Inventory Planning",
    schema: Pip.ProductResearch.ProfileInventoryPlanning,
    prev: "/compliance",
    next: "/branding"
end
