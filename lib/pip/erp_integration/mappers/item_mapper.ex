defmodule Pip.ERPIntegration.Mappers.ItemMapper do
  @moduledoc """
  Maps PIP Product schema → ERPNext Item payload.

  ERPNext Item API: POST /api/resource/Item
  Documentation: https://docs.erpnext.com/docs/v14/user/manual/en/stock/item

  ## Field Mapping
  | PIP Field          | ERPNext Field        | Notes                    |
  |--------------------|---------------------|--------------------------|
  | product.name       | item_name            | Required                 |
  | product.sku        | item_code            | Required, unique         |
  | product.brand      | brand                | Optional                 |
  | product.barcode    | barcodes[].barcode   | Optional                 |
  | category.name      | item_group           | Must exist in ERPNext    |
  | product.description| description          | HTML allowed             |
  """

  alias Pip.Catalog.Product

  @doc "Converts a PIP Product to an ERPNext Item payload."
  def to_erpnext_item(%Product{} = product) do
    %{
      "doctype" => "Item",
      "item_code" => product.sku || generate_item_code(product),
      "item_name" => product.name,
      "item_group" => get_item_group(product),
      "description" => product.description || product.name,
      "brand" => product.brand,
      "is_stock_item" => product.product_type in [:physical, :bundle],
      "is_purchase_item" => 1,
      "is_sales_item" => 1,
      "disabled" => 0,
      "barcodes" => build_barcodes(product),
      "custom_pip_product_id" => product.id,
      "custom_origin_country" => product.origin_country
    }
    |> remove_nil_values()
  end

  # ── Private ────────────────────────────────────────────────────────────────

  defp get_item_group(%Product{category: %{name: name}}) when is_binary(name), do: name
  defp get_item_group(_), do: "All Item Groups"

  defp build_barcodes(%Product{barcode: nil}), do: []

  defp build_barcodes(%Product{barcode: barcode}) do
    [%{"barcode" => barcode, "barcode_type" => "EAN"}]
  end

  defp generate_item_code(%Product{name: name, id: id}) do
    # Generate a code when no SKU: first 3 chars + last 6 of UUID
    prefix = name |> String.upcase() |> String.replace(~r/[^A-Z]/, "") |> String.slice(0, 3)
    suffix = String.slice(id, -6, 6) |> String.upcase()
    "#{prefix}-#{suffix}"
  end

  defp remove_nil_values(map) do
    Enum.reject(map, fn {_k, v} -> is_nil(v) end) |> Map.new()
  end
end
