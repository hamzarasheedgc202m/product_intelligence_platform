defmodule Pip.Acquisition.Worker.ValidationWorker do
  @moduledoc "Oban worker that runs validation rules against normalized products."
  use Oban.Worker, queue: :acquisition, max_attempts: 3

  alias Pip.Validation
  alias Pip.Normalization
  alias Pip.Acquisition

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"normalized_product_id" => np_id}}) do
    np = Normalization.get_normalized_product!(np_id)

    product_data = %{
      product_name: np.product_name,
      brand: np.brand,
      category: np.category,
      price: np.price,
      currency: np.currency,
      barcode: np.barcode,
      sku: np.sku,
      supplier_name: np.supplier_name,
      country_of_origin: np.country_of_origin,
      image_url: np.image_url,
      source_type: np.source_type,
      collected_at: np.collected_at,
      raw_data: np.raw_data
    }

    result = Validation.validate_product(product_data)

    Normalization.update_normalized_product(np, %{
      validation_status: result.status,
      confidence_score: result.confidence
    })

    if result.status == :failed do
      Acquisition.log_error(
        "validation",
        "validation_failed",
        "Product #{np.id} validation failed",
        source_id: np.id,
        severity: "warning"
      )
    end

    :ok
  rescue
    e ->
      Acquisition.log_error("validation", "worker_error", Exception.message(e), source_id: np_id)
      {:error, Exception.message(e)}
  end

  def enqueue(np_id) do
    %{"normalized_product_id" => np_id}
    |> new(priority: 50)
    |> Oban.insert()
  end

  def enqueue_batch(normalized_product_ids) do
    normalized_product_ids
    |> Enum.map(fn np_id ->
      %{"normalized_product_id" => np_id}
      |> new(priority: 50)
    end)
    |> Oban.insert_all()
  end
end
