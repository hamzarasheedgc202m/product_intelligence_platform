defmodule PipWeb.Live.Research.ProfileProcurementLive do
  @moduledoc "Profile section — Procurement Details."

  use PipWeb.Live.Research.ProfileSectionBase,
    section: :procurement,
    label: "Procurement Details",
    schema: Pip.ProductResearch.ProfileProcurement,
    prev: "/pricing",
    next: "/storage"
end
