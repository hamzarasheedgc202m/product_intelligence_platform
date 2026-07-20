defmodule Pip.MarketResearch.Dedupe do
  @moduledoc "Simple deduplication for suppliers: groups by normalized name or host and assigns a canonical supplier id."

  alias Pip.Repo
  alias Pip.MarketResearch.Supplier
  alias Pip.MarketResearch.NormalizedMarketListing
  import Ecto.Query, only: [from: 2]

  @doc "Run deduplication pass. Returns {:ok, report}"
  def run do
    suppliers = Repo.all(from s in Supplier, order_by: [asc: s.inserted_at])

    groups =
      suppliers
      |> Enum.group_by(&normalize_key/1)
      |> Enum.filter(fn {_k, v} -> length(v) > 1 end)

    report =
      groups
      |> Enum.map(fn {key, items} -> process_group(key, items) end)

    {:ok, report}
  end

  @doc "Enqueue a background dedupe job via Oban"
  def enqueue do
    Pip.MarketResearch.Workers.DedupeWorker.new(%{})
    |> Oban.insert()
  end

  defp process_group(key, items) do
    # choose canonical = earliest inserted
    canonical = Enum.min_by(items, &(&1.inserted_at || ~U[1970-01-01 00:00:00Z]))
    duplicates = Enum.reject(items, &(&1.id == canonical.id))

    Enum.each(duplicates, fn dup ->
      Repo.update_all(from(s in Supplier, where: s.id == ^dup.id),
        set: [canonical_supplier_id: canonical.id]
      )

      # update listings to point to canonical supplier id
      Repo.update_all(from(l in NormalizedMarketListing, where: l.supplier_id == ^dup.id),
        set: [supplier_id: canonical.id]
      )
    end)

    %{key: key, canonical: canonical.id, merged: Enum.map(duplicates, & &1.id)}
  end

  defp normalize_key(%Supplier{name: name, website: website}) do
    host =
      case website do
        nil ->
          ""

        w ->
          uri = String.trim(w)

          case URI.parse(uri) do
            %URI{host: h} when is_binary(h) -> String.downcase(h)
            _ -> String.downcase(uri)
          end
      end

    n = (name || "") |> String.downcase() |> String.replace(~r/[^a-z0-9]/, "")
    if n == "" and host != "", do: host, else: n <> "|" <> host
  end
end
