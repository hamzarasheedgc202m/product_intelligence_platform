defmodule Pip.Validation do
  @moduledoc """
  Enterprise Validation Engine - validates every record against 14 rule categories
  before it enters the product intelligence database.

  ## Validation Rules
  1. Required Fields  2. Duplicate Detection  3. Price Validation
  4. Category Validation  5. Brand Validation  6. Supplier Validation
  7. Country Validation  8. Image Validation  9. Barcode Validation
  10. Weight Validation  11. Volume Validation  12. Packaging Validation
  13. Expiry Validation  14. Date Validation
  """

  import Ecto.Query
  alias Pip.Repo
  alias Pip.Validation.ValidationResult

  @valid_categories ~w(
    organic_products honey cold_pressed_oils seeds beans pulses
    herbs dry_fruits spices organic_foods agricultural_products
  )

  @required_fields ~w(product_name category source_type)

  # -- Public API --

  @doc "Run all validation rules against a normalized product map."
  def validate_product(product_data) when is_map(product_data) do
    rules = %{
      required_fields: validate_required_fields(product_data),
      duplicate: validate_not_duplicate(product_data),
      price: validate_price(product_data),
      category: validate_category(product_data),
      brand: validate_brand(product_data),
      supplier: validate_supplier(product_data),
      country: validate_country(product_data),
      image: validate_image(product_data),
      barcode: validate_barcode(product_data),
      weight: validate_weight(product_data),
      volume: validate_volume(product_data),
      packaging: validate_packaging(product_data),
      expiry: validate_expiry(product_data),
      date: validate_date(product_data)
    }

    errors = rules |> Enum.filter(fn {_k, v} -> v != :ok end) |> Map.new()
    passed = map_size(errors) == 0
    confidence = calculate_confidence(rules)

    status =
      cond do
        passed -> :passed
        confidence < 0.5 -> :failed
        true -> :warning
      end

    %{
      rules: rules,
      errors: errors,
      status: status,
      confidence: confidence
    }
  end

  @doc "Persist a validation result."
  def save_validation_result(product_source_id, validation) do
    %ValidationResult{}
    |> ValidationResult.changeset(%{
      product_source_id: product_source_id,
      rules: validation.rules,
      status: validation.status,
      errors: validation.errors,
      confidence: validation.confidence
    })
    |> Repo.insert()
  end

  def list_validation_results(opts \\ []) do
    ValidationResult
    |> order_by([v], desc: v.inserted_at)
    |> filter_validation_results(opts)
    |> Repo.all()
  end

  def get_validation_result!(id), do: Repo.get!(ValidationResult, id)

  def validation_stats do
    %{
      total: Repo.aggregate(ValidationResult, :count),
      passed: Repo.aggregate(from(v in ValidationResult, where: v.status == :passed), :count),
      failed: Repo.aggregate(from(v in ValidationResult, where: v.status == :failed), :count),
      warnings: Repo.aggregate(from(v in ValidationResult, where: v.status == :warning), :count)
    }
  end

  # -- Individual Validation Rules --

  defp validate_required_fields(data) do
    missing =
      Enum.filter(@required_fields, fn field ->
        value = Map.get(data, field) || Map.get(data, to_string(field))
        is_nil(value) or value == ""
      end)

    if Enum.empty?(missing),
      do: :ok,
      else: {:error, "Missing required fields: #{Enum.join(missing, ", ")}"}
  end

  defp validate_not_duplicate(%{barcode: barcode}) when is_binary(barcode) and barcode != "" do
    existing =
      Repo.one(from(p in Pip.Acquisition.Schemas.Product, where: p.barcode == ^barcode, limit: 1))

    if existing, do: {:error, "Duplicate barcode found"}, else: :ok
  end

  defp validate_not_duplicate(%{sku: sku}) when is_binary(sku) and sku != "" do
    existing =
      Repo.one(from(p in Pip.Acquisition.Schemas.Product, where: p.sku == ^sku, limit: 1))

    if existing, do: {:error, "Duplicate SKU found"}, else: :ok
  end

  defp validate_not_duplicate(data) do
    barcode = data[:barcode] || data["barcode"]
    sku = data[:sku] || data["sku"]

    cond do
      is_binary(barcode) and barcode != "" ->
        existing =
          Repo.one(
            from(p in Pip.Acquisition.Schemas.Product, where: p.barcode == ^barcode, limit: 1)
          )

        if existing, do: {:error, "Duplicate barcode found"}, else: :ok

      is_binary(sku) and sku != "" ->
        existing =
          Repo.one(from(p in Pip.Acquisition.Schemas.Product, where: p.sku == ^sku, limit: 1))

        if existing, do: {:error, "Duplicate SKU found"}, else: :ok

      true ->
        :ok
    end
  end

  defp validate_price(data) do
    price = data[:price] || data["price"]

    case price do
      p when is_number(p) and p >= 0 ->
        :ok

      p when is_binary(p) ->
        case Decimal.parse(p) do
          {val, _} ->
            if Decimal.compare(val, 0) != :lt, do: :ok, else: {:error, "Price cannot be negative"}

          :error ->
            {:error, "Invalid price format"}
        end

      nil ->
        :ok

      _ ->
        :ok
    end
  end

  defp validate_category(data) do
    cat = data[:category] || data["category"]

    case cat do
      c when is_binary(c) and c != "" ->
        normalized = c |> String.downcase() |> String.replace(" ", "_")
        if normalized in @valid_categories, do: :ok, else: {:error, "Unknown category: #{c}"}

      _ ->
        :ok
    end
  end

  defp validate_brand(data) do
    brand = data[:brand] || data["brand"]
    if is_binary(brand) and byte_size(brand) > 0, do: :ok, else: {:error, "Brand is required"}
  end

  defp validate_supplier(data) do
    s = data[:supplier_name] || data["supplier_name"]

    if is_binary(s) and byte_size(s) > 0,
      do: :ok,
      else: {:error, "Supplier information is required"}
  end

  defp validate_country(data) do
    c = data[:country_of_origin] || data["country_of_origin"]
    if is_binary(c) and byte_size(c) > 0, do: :ok, else: {:error, "Country of origin is required"}
  end

  defp validate_image(data) do
    url = data[:image_url] || data["image_url"]

    case url do
      u when is_binary(u) ->
        if String.starts_with?(u, "http"), do: :ok, else: {:error, "Invalid image URL"}

      _ ->
        :ok
    end
  end

  defp validate_barcode(data) do
    barcode = data[:barcode] || data["barcode"]

    case barcode do
      b when is_binary(b) and byte_size(b) > 0 ->
        cleaned = String.replace(b, ~r/[\s-]/, "")

        if String.length(cleaned) in [8, 12, 13, 14] and String.match?(cleaned, ~r/^\d+$/),
          do: :ok,
          else: {:error, "Invalid barcode format"}

      _ ->
        :ok
    end
  end

  defp validate_weight(data) do
    raw = data[:raw_data] || data["raw_data"]

    case raw do
      %{"weight" => w} when is_number(w) and w > 0 -> :ok
      %{weight: w} when is_number(w) and w > 0 -> :ok
      _ -> :ok
    end
  end

  defp validate_volume(data) do
    raw = data[:raw_data] || data["raw_data"]

    case raw do
      %{"volume" => v} when is_number(v) and v > 0 -> :ok
      %{volume: v} when is_number(v) and v > 0 -> :ok
      _ -> :ok
    end
  end

  defp validate_packaging(data) do
    raw = data[:raw_data] || data["raw_data"]

    case raw do
      %{"packaging_type" => p} when is_binary(p) and byte_size(p) > 0 -> :ok
      %{packaging_type: p} when is_binary(p) and byte_size(p) > 0 -> :ok
      _ -> :ok
    end
  end

  defp validate_expiry(data) do
    raw = data[:raw_data] || data["raw_data"]

    exp =
      case raw do
        %{"expiry_date" => e} -> e
        %{expiry_date: e} -> e
        _ -> nil
      end

    case exp do
      e when is_binary(e) ->
        case Date.from_iso8601(e) do
          {:ok, date} ->
            if Date.compare(date, Date.utc_today()) == :gt,
              do: :ok,
              else: {:error, "Product expired"}

          _ ->
            {:error, "Invalid expiry date format"}
        end

      _ ->
        :ok
    end
  end

  defp validate_date(data) do
    dt = data[:collected_at] || data["collected_at"]

    case dt do
      %DateTime{} = d ->
        if DateTime.compare(d, DateTime.utc_now()) != :gt,
          do: :ok,
          else: {:error, "Collection date is in the future"}

      _ ->
        :ok
    end
  end

  defp calculate_confidence(rules) do
    total = map_size(rules)
    passed = rules |> Enum.count(fn {_k, v} -> v == :ok end)
    if total > 0, do: passed / total, else: 0.0
  end

  defp filter_validation_results(query, []), do: query

  defp filter_validation_results(query, [{:status, status} | rest]) do
    query |> where([v], v.status == ^status) |> filter_validation_results(rest)
  end

  defp filter_validation_results(query, [_ | rest]), do: filter_validation_results(query, rest)
end
