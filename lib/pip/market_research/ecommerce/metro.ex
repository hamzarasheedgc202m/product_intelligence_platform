defmodule Pip.MarketResearch.Ecommerce.Metro do
  @moduledoc "Metro-online.pk product search via Google site-specific search."

  alias Pip.MarketResearch.Ecommerce.GoogleSiteSearch

  @domain "metro-online.pk"

  def search(product_name) do
    GoogleSiteSearch.search(product_name, @domain, "metro")
  end
end
