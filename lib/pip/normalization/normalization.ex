defmodule Pip.Normalization do
  @moduledoc """
  Normalization Engine — converts every data source into the universal product schema.

  ## Universal Schema Fields
  product_name, brand, category, subcategory, sku, barcode, price,
  currency, stock_status, country_of_origin, supplier_name, supplier_url,
  image_url, description, ingredients, nutrition_facts, certifications,
  warranty_info, tags, source_url, source_type, collected_at, confidence_score
  """

  import Ecto.Query
  alias Pip.Repo
  alias Pip.Acquisition.Schemas.NormalizedProduct

  # ── Category Mapping ───────────────────────────────────────────────────

  @category_aliases %{
    "honey" => "honey",
    "raw honey" => "honey",
    "pure honey" => "honey",
    "manuka honey" => "honey",
    "sidr honey" => "honey",
    "oil" => "cold_pressed_oils",
    "olive oil" => "cold_pressed_oils",
    "coconut oil" => "cold_pressed_oils",
    "cold pressed oil" => "cold_pressed_oils",
    "mustard oil" => "cold_pressed_oils",
    "seeds" => "seeds",
    "chia seeds" => "seeds",
    "flax seeds" => "seeds",
    "sesame seeds" => "seeds",
    "sunflower seeds" => "seeds",
    "pumpkin seeds" => "seeds",
    "beans" => "beans",
    "lentils" => "pulses",
    "pulses" => "pulses",
    "daal" => "pulses",
    "herbs" => "herbs",
    "dry fruits" => "dry_fruits",
    "nuts" => "dry_fruits",
    "almonds" => "dry_fruits",
    "walnuts" => "dry_fruits",
    "pistachios" => "dry_fruits",
    "spices" => "spices",
    "masala" => "spices",
    "turmeric" => "spices",
    "organic food" => "organic_foods",
    "organic product" => "organic_products",
    "agriculture" => "agricultural_products",
    "farm" => "agricultural_products"
  }

  # ── Currency Detection ─────────────────────────────────────────────────

  @currency_patterns %{
    "PKR" => [~r/Rs\.?/, ~r/PKR/, ~r/₨/],
    "USD" => [~r/\$USD/, ~r/USD/],
    "EUR" => [~r/€/]
  }

  # ── Public API ─────────────────────────────────────────────────────────

  @doc "Normalize a raw data map into the universal schema."
  def normalize(raw_data, connector_type \\ "unknown") when is_map(raw_data) do
    %{
      product_name: extract_product_name(raw_data),
      brand: extract_brand(raw_data),
      category: normalize_category(raw_data),
      subcategory: raw_data[:subcategory] || raw_data["subcategory"],
      sku: extract_sku(raw_data),
      barcode: extract_barcode(raw_data),
      price: extract_price(raw_data),
      currency: detect_currency(raw_data),
      stock_status: raw_data[:stock_status] || raw_data["stock_status"] || "unknown",
      country_of_origin:
        raw_data[:country_of_origin] || raw_data["country_of_origin"] || "Pakistan",
      supplier_name: raw_data[:supplier_name] || raw_data["supplier_name"],
      supplier_url: raw_data[:supplier_url] || raw_data["supplier_url"],
      image_url: raw_data[:image_url] || raw_data["image_url"],
      description: clean_text(raw_data[:description] || raw_data["description"]),
      ingredients: raw_data[:ingredients] || raw_data["ingredients"],
      nutrition_facts: raw_data[:nutrition_facts] || raw_data["nutrition_facts"],
      certifications: extract_certifications(raw_data),
      warranty_info: raw_data[:warranty_info] || raw_data["warranty_info"],
      tags: extract_tags(raw_data),
      source_url: raw_data[:source_url] || raw_data["source_url"],
      source_type: connector_type,
      collected_at: DateTime.utc_now(),
      confidence_score: 0.0,
      raw_data: raw_data
    }
  end

  @doc "Normalize and persist a product."
  def normalize_and_save(raw_data, connector_type, opts \\ []) do
    normalized = normalize(raw_data, connector_type)

    %NormalizedProduct{}
    |> NormalizedProduct.changeset(
      Map.merge(normalized, %{
        connector_id: opts[:connector_id],
        research_job_id: opts[:research_job_id],
        source_product_id: opts[:source_product_id]
      })
    )
    |> Repo.insert()
  end

  @doc "Batch normalize multiple raw data records."
  def batch_normalize(raw_records, connector_type, opts \\ []) when is_list(raw_records) do
    raw_records
    |> Enum.map(fn raw ->
      case normalize_and_save(raw, connector_type, opts) do
        {:ok, product} -> {:ok, product}
        {:error, changeset} -> {:error, changeset}
      end
    end)
  end

  @doc "List normalized products with filters."
  def list_normalized_products(opts \\ []) do
    NormalizedProduct
    |> order_by([np], desc: np.inserted_at)
    |> filter_normalized_products(opts)
    |> Repo.all()
  end

  def get_normalized_product!(id), do: Repo.get!(NormalizedProduct, id)

  def update_normalized_product(%NormalizedProduct{} = np, attrs) do
    np
    |> NormalizedProduct.changeset(attrs)
    |> Repo.update()
  end

  def update_validation_status(%NormalizedProduct{} = np, status) do
    np
    |> NormalizedProduct.changeset(%{validation_status: status})
    |> Repo.update()
  end

  def update_normalization_status(%NormalizedProduct{} = np, status) do
    np
    |> NormalizedProduct.changeset(%{normalization_status: status})
    |> Repo.update()
  end

  def normalization_stats do
    %{
      total: Repo.aggregate(NormalizedProduct, :count),
      pending:
        Repo.aggregate(
          from(n in NormalizedProduct, where: n.normalization_status == :pending),
          :count
        ),
      completed:
        Repo.aggregate(
          from(n in NormalizedProduct, where: n.normalization_status == :completed),
          :count
        ),
      failed:
        Repo.aggregate(
          from(n in NormalizedProduct, where: n.normalization_status == :failed),
          :count
        ),
      validation_pending:
        Repo.aggregate(
          from(n in NormalizedProduct, where: n.validation_status == :pending),
          :count
        ),
      validation_passed:
        Repo.aggregate(
          from(n in NormalizedProduct, where: n.validation_status == :passed),
          :count
        ),
      validation_failed:
        Repo.aggregate(
          from(n in NormalizedProduct, where: n.validation_status == :failed),
          :count
        )
    }
  end

  # ── Extraction Helpers ─────────────────────────────────────────────────

  defp extract_product_name(data) do
    data[:product_name] || data["product_name"] ||
      data[:name] || data["name"] ||
      data[:title] || data["title"] ||
      data[:item_name] || data["item_name"] ||
      "Unknown Product"
  end

  defp extract_brand(data) do
    data[:brand] || data["brand"] ||
      data[:brand_name] || data["brand_name"] ||
      data[:manufacturer] || data["manufacturer"] ||
      data[:supplier_name] || data["supplier_name"]
  end

  defp extract_sku(data) do
    data[:sku] || data["sku"] ||
      data[:item_code] || data["item_code"] ||
      data[:product_code] || data["product_code"] ||
      data[:article_number] || data["article_number"]
  end

  defp extract_barcode(data) do
    data[:barcode] || data["barcode"] ||
      data[:gtin] || data["gtin"] ||
      data[:upc] || data["upc"] ||
      data[:ean] || data["ean"]
  end

  defp extract_price(data) do
    price =
      data[:price] || data["price"] ||
        data[:unit_price] || data["unit_price"] ||
        data[:retail_price] || data["retail_price"]

    case price do
      p when is_number(p) ->
        p

      p when is_binary(p) ->
        cleaned = String.replace(p, ~r/[,\s PKR$₨€]/, "")

        case Float.parse(cleaned) do
          {val, _} -> val
          :error -> nil
        end

      _ ->
        nil
    end
  end

  defp detect_currency(data) do
    raw = inspect(data)

    Enum.find_value(@currency_patterns, "PKR", fn {currency, patterns} ->
      if Enum.any?(patterns, &Regex.match?(&1, raw)), do: currency
    end)
  end

  defp normalize_category(data) do
    raw = data[:category] || data["category"] || data[:type] || data["type"] || ""
    normalized = raw |> String.downcase() |> String.trim()
    Map.get(@category_aliases, normalized, normalized)
  end

  defp extract_certifications(data) do
    certs = data[:certifications] || data["certifications"] || data[:certifications_list] || []

    case certs do
      list when is_list(list) -> Enum.map(list, &to_string/1)
      str when is_binary(str) -> String.split(str, ",") |> Enum.map(&String.trim/1)
      _ -> []
    end
  end

  defp extract_tags(data) do
    tags = data[:tags] || data["tags"] || []

    case tags do
      list when is_list(list) -> Enum.map(list, &to_string/1)
      str when is_binary(str) -> String.split(str, ",") |> Enum.map(&String.trim/1)
      _ -> []
    end
  end

  defp clean_text(nil), do: nil

  defp clean_text(text) when is_binary(text) do
    text
    |> String.replace(~r/<[^>]+>/, "")
    |> String.replace(~r/\s+/, " ")
    |> String.trim()
  end

  defp clean_text(text), do: text

  defp filter_normalized_products(query, []), do: query

  defp filter_normalized_products(query, [{:category, cat} | rest]) do
    query |> where([np], np.category == ^cat) |> filter_normalized_products(rest)
  end

  defp filter_normalized_products(query, [{:brand, brand} | rest]) do
    query |> where([np], np.brand == ^brand) |> filter_normalized_products(rest)
  end

  defp filter_normalized_products(query, [{:validation_status, status} | rest]) do
    query |> where([np], np.validation_status == ^status) |> filter_normalized_products(rest)
  end

  defp filter_normalized_products(query, [{:normalization_status, status} | rest]) do
    query |> where([np], np.normalization_status == ^status) |> filter_normalized_products(rest)
  end

  defp filter_normalized_products(query, [{:connector_id, cid} | rest]) do
    query |> where([np], np.connector_id == ^cid) |> filter_normalized_products(rest)
  end

  defp filter_normalized_products(query, [_ | rest]), do: filter_normalized_products(query, rest)
end
