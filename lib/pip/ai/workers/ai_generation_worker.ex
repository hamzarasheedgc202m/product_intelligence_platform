defmodule Pip.AI.Workers.AIGenerationWorker do
  @moduledoc """
  Oban worker for async AI content generation.

  Processes jobs from the `:ai` queue.
  Retries up to 3 times with exponential backoff on failure.

  ## Job Schema
  ```json
  {
    "product_id": "uuid",
    "output_type": "swot_analysis | market_strategy | pricing_strategy | risk_mitigation",
    "requested_by": "user_uuid"
  }
  ```
  """

  use Oban.Worker,
    queue: :ai,
    max_attempts: 3,
    unique: [period: 300, fields: [:args]]

  require Logger

  alias Pip.AI

  alias Pip.AI.Generators.{
    SwotGenerator,
    StrategyGenerator,
    PricingGenerator,
    RiskGenerator
  }

  @impl Oban.Worker
  def perform(%Oban.Job{args: %{"product_id" => product_id, "output_type" => type_str} = args}) do
    output_type = String.to_existing_atom(type_str)
    requested_by = args["requested_by"]
    started_at = System.monotonic_time(:millisecond)

    Logger.info("AI Generation started", product_id: product_id, output_type: type_str)

    product = Pip.Catalog.get_product!(product_id)

    profile =
      Pip.ProductResearch.get_profile_by_product!(product_id)
      |> Pip.Repo.preload(:basic_info)

    result =
      case output_type do
        :swot_analysis -> SwotGenerator.generate(product, profile)
        :market_strategy -> StrategyGenerator.generate(product, profile)
        :pricing_strategy -> PricingGenerator.generate(product, profile)
        :risk_mitigation -> RiskGenerator.generate(product, profile)
      end

    elapsed_ms = System.monotonic_time(:millisecond) - started_at

    case result do
      {:ok, content, model_info} ->
        AI.store_output(%{
          product_id: product_id,
          output_type: output_type,
          status: :completed,
          content: content,
          model_used: model_info.model,
          prompt_tokens: model_info.prompt_tokens,
          completion_tokens: model_info.completion_tokens,
          generation_ms: elapsed_ms,
          requested_by: requested_by
        })

        Logger.info("AI Generation completed",
          product_id: product_id,
          output_type: type_str,
          ms: elapsed_ms
        )

        :ok

      {:error, reason} ->
        Logger.error("AI Generation failed",
          product_id: product_id,
          output_type: type_str,
          reason: inspect(reason)
        )

        {:error, reason}
    end
  end
end
