defmodule Pip.MarketResearch do
  @moduledoc """
  Automated Pakistan market research — web search, e-commerce prices,
  trends, and demand signals. Used by Analysis Oban workers.
  """

  alias Pip.MarketResearch.{Search, Ecommerce, Trends, Synthesizer}

  def search_internet(product_name), do: Search.multi_search(internet_queries(product_name))
  def search_ecommerce(product_name), do: Ecommerce.search_product(product_name)
  def search_trends(product_name), do: Trends.analyze(product_name)
  def search_demand(product_name), do: Search.multi_search(demand_queries(product_name))
  def search_suppliers(product_name), do: Search.multi_search(supplier_queries(product_name))
  def search_organic(product_name), do: Search.multi_search(organic_queries(product_name))
  def search_competitors(product_name), do: Search.multi_search(competitor_queries(product_name))

  def synthesize(product_name, worker_type, evidence, schema_prompt) do
    Synthesizer.synthesize(product_name, worker_type, evidence, schema_prompt)
  end

  defp internet_queries(name) do
    [
      "#{name} Pakistan news",
      "#{name} Pakistan blog review",
      "#{name} organic Pakistan",
      "#{name} health benefits Pakistan"
    ]
  end

  defp demand_queries(name) do
    [
      "#{name} demand Pakistan",
      "how many people search #{name} Pakistan",
      "#{name} market size Pakistan FMCG",
      "#{name} basic need or luxury Pakistan"
    ]
  end

  defp supplier_queries(name) do
    [
      "#{name} wholesaler Pakistan",
      "#{name} manufacturer Pakistan",
      "#{name} distributor importer Pakistan"
    ]
  end

  defp organic_queries(name) do
    [
      "#{name} organic store Pakistan",
      "#{name} health food store Karachi Lahore",
      "organic #{name} Pakistan price"
    ]
  end

  defp competitor_queries(name) do
    [
      "#{name} brands Pakistan",
      "#{name} competitors Pakistan market",
      "top #{name} sellers Pakistan"
    ]
  end
end
