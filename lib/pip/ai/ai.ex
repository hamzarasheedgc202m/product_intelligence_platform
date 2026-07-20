defmodule Pip.AI do
  @moduledoc """
  The AI context.

  Manages AI-generated outputs for products:
  - SWOT Analysis
  - Market Entry Strategy
  - Pricing Strategy
  - Risk Mitigation Plan

  ## Design Decisions
  - AI outputs are SUGGESTIONS only — humans make final decisions
  - Each generation is stored with version and model info for audit
  - Oban workers handle async generation — UI shows "generating..." state
  - Failed generations are retried automatically via Oban
  """

  import Ecto.Query, warn: false

  alias Pip.Repo
  alias Pip.AI.{AIOutput}
  alias Pip.AI.Workers.AIGenerationWorker

  @output_types ~w[swot_analysis market_strategy pricing_strategy risk_mitigation]a

  @doc "Returns all AI outputs for a product."
  def list_outputs(product_id) do
    from(o in AIOutput,
      where: o.product_id == ^product_id,
      order_by: [desc: o.inserted_at]
    )
    |> Repo.all()
  end

  @doc "Gets the latest AI output of a specific type for a product."
  def get_latest_output(product_id, output_type) do
    from(o in AIOutput,
      where: o.product_id == ^product_id and o.output_type == ^output_type,
      order_by: [desc: o.inserted_at],
      limit: 1
    )
    |> Repo.one()
  end

  @doc "Enqueues an AI generation job. Returns immediately (async)."
  def enqueue_generation(product_id, output_type, requested_by_user_id)
      when output_type in @output_types do
    %{
      product_id: product_id,
      output_type: Atom.to_string(output_type),
      requested_by: requested_by_user_id
    }
    |> AIGenerationWorker.new()
    |> Oban.insert()
  end

  @doc "Enqueues all 4 AI generation jobs for a product."
  def enqueue_all_generations(product_id, user_id) do
    Enum.map(@output_types, fn type ->
      enqueue_generation(product_id, type, user_id)
    end)
  end

  @doc "Stores a completed AI output."
  def store_output(attrs) do
    %AIOutput{}
    |> AIOutput.changeset(attrs)
    |> Repo.insert()
    |> broadcast_change(:ai_output_ready)
  end

  @doc "Marks an AI output as failed."
  def mark_failed(output_id, error_message) do
    Repo.get!(AIOutput, output_id)
    |> Ecto.Changeset.change(status: :failed, error_message: error_message)
    |> Repo.update()
  end

  @doc "Returns valid output types."
  def output_types, do: @output_types

  defp broadcast_change({:ok, output} = result, event) do
    Phoenix.PubSub.broadcast(Pip.PubSub, "ai:product:#{output.product_id}", {event, output})
    result
  end

  defp broadcast_change(error, _), do: error
end
