defmodule Pip.MarketResearch.Storage do
  @moduledoc """
  Persistence helpers for market research: raw results and normalized listings.
  """

  alias Pip.Repo
  alias Pip.MarketResearch.{RawSearchResult, NormalizedMarketListing}
  alias Pip.MarketResearch.Supplier

  def insert_raw_search(attrs) when is_map(attrs) do
    %RawSearchResult{}
    |> RawSearchResult.changeset(attrs)
    |> Repo.insert()
  end

  def insert_normalized_listing(attrs) when is_map(attrs) do
    %NormalizedMarketListing{}
    |> NormalizedMarketListing.changeset(attrs)
    |> Repo.insert()
  end

  def insert_normalized_listings(list) when is_list(list) do
    list
    |> Enum.map(&insert_normalized_listing/1)
  end

  @doc "Insert or return existing supplier by website or name. Returns {:ok, supplier}"
  def insert_or_get_supplier(attrs) when is_map(attrs) do
    website = attrs[:website]
    name = attrs[:name]

    cond do
      website ->
        case Repo.get_by(Supplier, website: website) do
          nil -> insert_supplier(attrs)
          sup -> {:ok, sup}
        end

      name ->
        case Repo.get_by(Supplier, name: name) do
          nil -> insert_supplier(attrs)
          sup -> {:ok, sup}
        end

      true ->
        insert_supplier(attrs)
    end
  end

  defp insert_supplier(attrs) do
    %Supplier{}
    |> Supplier.changeset(%{
      name: attrs[:name] || "unknown",
      website: attrs[:website],
      phone: attrs[:phone],
      address: attrs[:address],
      source_urls: attrs[:source_urls] || %{},
      metadata: attrs[:metadata] || %{}
    })
    |> Repo.insert()
  end
end
