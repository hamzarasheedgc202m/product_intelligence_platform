defmodule Pip.MarketResearch.PriceAnalyzer do
  @moduledoc "Extracts and aggregates PKR prices from listings and text."

  @price_regex ~r/(?:Rs\.?|PKR)\s*([\d,]+(?:\.\d+)?)/i
  @bare_price_regex ~r/\b([\d]{2,6})(?:\.\d{2})?\s*(?:\/\s*kg|per\s*kg|kg)?/i

  def parse_price(nil), do: nil
  def parse_price(""), do: nil

  def parse_price(text) when is_binary(text) do
    case Regex.run(@price_regex, text) do
      [_, amount] ->
        to_decimal(amount)

      _ ->
        case Regex.run(@bare_price_regex, text) do
          [_, amount] -> to_decimal(amount)
          _ -> nil
        end
    end
  end

  def parse_price(%Decimal{} = d), do: d
  def parse_price(n) when is_number(n), do: Decimal.new("#{n}")

  def analyze(listings) when is_list(listings) do
    prices =
      listings
      |> Enum.map(& &1.price_pkr)
      |> Enum.reject(&is_nil/1)
      |> Enum.map(&Decimal.to_float/1)

    case prices do
      [] ->
        %{lowest: nil, highest: nil, average: nil, median: nil, count: 0, currency: "PKR"}

      ps ->
        sorted = Enum.sort(ps)
        count = length(ps)
        avg = Enum.sum(ps) / count
        mid = Enum.at(sorted, div(count, 2))

        %{
          lowest: Decimal.new("#{Enum.min(ps)}"),
          highest: Decimal.new("#{Enum.max(ps)}"),
          average: Decimal.new("#{Float.round(avg, 2)}"),
          median: Decimal.new("#{mid}"),
          count: count,
          currency: "PKR"
        }
    end
  end

  defp to_decimal(amount) do
    cleaned = String.replace(amount, ",", "")

    case Decimal.parse(cleaned) do
      {d, ""} -> d
      _ -> nil
    end
  end
end
