defmodule Pip.MarketResearch.Normalize do
  @moduledoc """
  Normalization helpers for market listings: parse prices, weights,
  convert to canonical units and compute price-per-kg.

  Functions are deterministic and evidence-based: they only transform
  what exists in the raw text and return `nil` when value cannot be
  reliably parsed.
  """

  alias Pip.MarketResearch.Storage

  @currency_regex ~r/(?<symbol>₹|Rs\.?|PKR|USD|US\$|\$|£|GBP)\s*(?<amount>[\d,]+(?:\.\d+)?)/i
  @number_regex ~r/(?<amount>[\d,]+(?:\.\d+)?)/

  # Unit lists intentionally removed to avoid unused attribute warnings

  @doc "Parse a price string and return {amount_float, currency} or nil."
  def parse_price(nil), do: nil

  def parse_price(text) when is_binary(text) do
    cleaned = String.replace(text, ~r/[\n\t]/, " ")

    case Regex.named_captures(@currency_regex, cleaned) do
      %{"amount" => amt, "symbol" => sym} ->
        amount = parse_number(amt)
        currency = detect_currency(sym)
        if amount, do: {amount, currency}, else: nil

      _ ->
        case Regex.named_captures(@number_regex, cleaned) do
          %{"amount" => amt} ->
            amount = parse_number(amt)
            if amount, do: {amount, "PKR"}, else: nil

          _ ->
            nil
        end
    end
  end

  defp parse_number(str) when is_binary(str) do
    str
    |> String.replace(",", "")
    |> String.trim()
    |> case do
      "" ->
        nil

      s ->
        case Float.parse(s) do
          {f, _} ->
            f

          :error ->
            case Integer.parse(s) do
              {i, _} -> i * 1.0
              :error -> nil
            end
        end
    end
  end

  defp detect_currency(sym) when is_binary(sym) do
    s = String.downcase(sym)

    cond do
      s =~ "usd" or s =~ "$" -> "USD"
      s =~ "£" or s =~ "gbp" -> "GBP"
      s =~ "rs" or s =~ "₹" or s =~ "pkr" -> "PKR"
      true -> String.upcase(String.trim(sym))
    end
  end

  @doc "Convert amount float and currency to integer cents (minor units).
  For PKR we use paisa (×100). Returns integer cents or nil."
  def to_cents({amount, _currency}) when is_number(amount) do
    multiplier = 100
    trunc(Float.round(amount * multiplier))
  end

  def to_cents(_), do: nil

  @doc "Parse weight or volume strings from title/snippet. Returns grams (integer) or nil."
  def parse_weight(text) when is_binary(text) do
    cleaned = String.downcase(text)

    # kg
    case Regex.run(~r/(?<num>[\d\.\,]+)\s*(kg|kilogram|kilograms)\b/i, cleaned) do
      [_, num, _unit] ->
        parse_number(num) |> maybe_to_grams(:kg)

      _ ->
        case Regex.run(~r/(?<num>[\d\.\,]+)\s*(g|gram|grams)\b/i, cleaned) do
          [_, num, _unit] ->
            parse_number(num) |> maybe_to_grams(:g)

          _ ->
            case Regex.run(~r/(?<num>[\d\.\,]+)\s*(ml|millilitre|milliliter)\b/i, cleaned) do
              [_, num, _unit] -> parse_number(num) |> maybe_to_grams(:ml)
              _ -> nil
            end
        end
    end
  end

  def parse_weight(_), do: nil

  defp maybe_to_grams(nil, _), do: nil
  defp maybe_to_grams(num, :kg), do: trunc(num * 1000)
  defp maybe_to_grams(num, :g), do: trunc(num)
  # treat ml as grams for water-like liquids
  defp maybe_to_grams(num, :ml), do: trunc(num)

  @doc "Compute price per kg cents from price_cents and weight_grams. Returns integer or nil."
  def price_per_kg_cents(price_cents, weight_grams)
      when is_integer(price_cents) and is_integer(weight_grams) and weight_grams > 0 do
    # price_per_kg = price_cents * 1000 / weight_grams
    trunc(div(price_cents * 1000, weight_grams))
  end

  def price_per_kg_cents(_, _), do: nil

  @doc "Normalize an aggregated result map and insert as normalized listing when product_name provided.
  Returns {:ok, record} or {:error, reason} or :skipped when insufficient data."
  def normalize_and_insert(result, product_name, opts \\ [])

  def normalize_and_insert(result, product_name, _opts)
      when is_map(result) and is_binary(product_name) do
    title = Map.get(result, :title) || Map.get(result, "title") || ""
    snippet = Map.get(result, :snippet) || Map.get(result, "snippet") || ""
    price_text = Map.get(result, :price_text) || Map.get(result, "price_text") || ""

    parsed_price = parse_price(price_text || title || snippet)
    price_cents = if parsed_price, do: to_cents(parsed_price), else: nil
    currency = if parsed_price, do: elem(parsed_price, 1), else: "PKR"

    weight_grams = parse_weight(title || snippet)

    price_per_kg =
      if price_cents && weight_grams, do: price_per_kg_cents(price_cents, weight_grams), else: nil

    # Attempt to extract seller/supplier information for enrichment
    seller_name =
      Map.get(result, :seller) || Map.get(result, "seller") || Map.get(result, :merchant) ||
        Map.get(result, "merchant") || nil

    seller_website =
      Map.get(result, :seller_website) || Map.get(result, "seller_website") ||
        Map.get(result, :merchant_url) || Map.get(result, "merchant_url") || nil

    supplier_id =
      if seller_name || seller_website do
        case Storage.insert_or_get_supplier(%{
               name: seller_name,
               website: seller_website,
               source_urls: %{url: Map.get(result, :url) || Map.get(result, "url")}
             }) do
          {:ok, sup} -> sup.id
          {:error, _} -> nil
        end
      else
        nil
      end

    attrs = %{
      product_name: product_name,
      title: title,
      url: Map.get(result, :url) || Map.get(result, "url"),
      platform:
        Map.get(result, :platform) || Map.get(result, "platform") || Map.get(result, :source) ||
          Map.get(result, "source"),
      supplier_id: supplier_id,
      seller: Map.get(result, :seller) || nil,
      manufacturer: Map.get(result, :manufacturer) || nil,
      weight_grams: weight_grams,
      package_size: nil,
      price_cents: price_cents,
      currency: currency,
      price_per_kg_cents: price_per_kg,
      availability: Map.get(result, :availability) || nil,
      rating: Map.get(result, :rating) || nil,
      reviews_count: Map.get(result, :reviews_count) || nil,
      source: Map.get(result, :source) || nil,
      fetched_at: DateTime.utc_now(),
      raw_data: result
    }

    # Validate and deduplicate before inserting
    case Pip.MarketResearch.Validate.validate_listing(attrs) do
      {:duplicate, existing} ->
        {:ok, existing}

      {:ok, meta} ->
        raw_data = Map.get(attrs, :raw_data, %{})
        attrs = Map.put(attrs, :raw_data, Map.put(raw_data, "validation", meta))

        case Storage.insert_normalized_listing(attrs) do
          {:ok, rec} -> {:ok, rec}
          err -> err
        end

      {:invalid, meta} ->
        # Still insert but mark low confidence in raw_data for traceability
        raw_data = Map.get(attrs, :raw_data, %{})
        attrs = Map.put(attrs, :raw_data, Map.put(raw_data, "validation", meta))

        case Storage.insert_normalized_listing(attrs) do
          {:ok, rec} -> {:ok, rec}
          err -> err
        end
    end
  end

  def normalize_and_insert(_, _, _), do: :skipped
end
