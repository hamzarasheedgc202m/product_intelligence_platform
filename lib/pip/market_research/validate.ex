defmodule Pip.MarketResearch.Validate do
  @moduledoc """
  Validation and deduplication helpers for normalized listings.

  - Ensures required fields exist
  - Performs basic sanity checks on price and weight
  - Detects duplicates by URL
  - Returns a `confidence` score and `reasons` for transparency
  """

  alias Pip.Repo
  alias Pip.MarketResearch.NormalizedMarketListing

  @doc "Validate a normalized listing attrs map. Returns {:ok, meta} or {:invalid, reasons}."
  def validate_listing(attrs) when is_map(attrs) do
    reasons = []

    reasons = if blank?(attrs[:title]), do: ["missing_title" | reasons], else: reasons
    reasons = if blank?(attrs[:url]), do: ["missing_url" | reasons], else: reasons

    reasons =
      cond do
        is_integer(attrs[:price_cents]) and attrs[:price_cents] > 0 -> reasons
        true -> ["invalid_or_missing_price" | reasons]
      end

    reasons =
      cond do
        is_integer(attrs[:weight_grams]) and attrs[:weight_grams] > 0 -> reasons
        true -> reasons
      end

    confidence = compute_confidence(reasons)

    # Deduplication: existing record with same URL
    existing =
      if attrs[:url] do
        Repo.get_by(NormalizedMarketListing, url: attrs[:url])
      else
        nil
      end

    cond do
      existing -> {:duplicate, existing}
      reasons == [] -> {:ok, %{confidence: confidence, reasons: []}}
      true -> {:invalid, %{confidence: confidence, reasons: Enum.reverse(reasons)}}
    end
  end

  defp blank?(nil), do: true
  defp blank?(s) when is_binary(s), do: String.trim(s) == ""
  defp blank?(_), do: false

  defp compute_confidence([]), do: 100

  defp compute_confidence(reasons) when is_list(reasons) do
    # Simple scoring: start at 100, subtract 25 per issue up to min 0
    base = 100
    penalty = Enum.count(reasons) * 25
    max(0, base - penalty)
  end
end
