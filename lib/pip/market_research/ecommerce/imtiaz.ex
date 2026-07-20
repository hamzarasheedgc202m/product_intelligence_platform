defmodule Pip.MarketResearch.Ecommerce.Imtiaz do
  @moduledoc "shop.imtiaz.com.pk product search via Google site-specific search."

  alias Pip.MarketResearch.Ecommerce.GoogleSiteSearch

  @domain "imtiaz.com.pk"

  def search(product_name) do
    GoogleSiteSearch.search(product_name, @domain, "imtiaz")
  end
end
