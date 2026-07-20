defmodule Pip.AI.AIOutput do
  @moduledoc "Stores AI-generated content for a product."

  use Ecto.Schema
  import Ecto.Changeset

  @primary_key {:id, :binary_id, autogenerate: true}
  @foreign_key_type :binary_id
  @timestamps_opts [type: :utc_datetime_usec]

  @output_types ~w[swot_analysis market_strategy pricing_strategy risk_mitigation]a
  @statuses ~w[pending generating completed failed]a

  schema "ai_outputs" do
    field :output_type, Ecto.Enum, values: @output_types
    field :status, Ecto.Enum, values: @statuses, default: :pending
    # Structured JSONB output from AI
    field :content, :map
    # Raw API response (for debugging)
    field :raw_response, :string
    # e.g. "gpt-4o-2024-11-20"
    field :model_used, :string
    field :prompt_tokens, :integer
    field :completion_tokens, :integer
    # How long it took to generate
    field :generation_ms, :integer
    field :error_message, :string
    field :version, :integer, default: 1

    belongs_to :product, Pip.Catalog.Product
    belongs_to :requested_by_user, Pip.Accounts.User, foreign_key: :requested_by

    timestamps()
  end

  def changeset(output, attrs) do
    output
    |> cast(attrs, [
      :product_id,
      :output_type,
      :status,
      :content,
      :raw_response,
      :model_used,
      :prompt_tokens,
      :completion_tokens,
      :generation_ms,
      :error_message,
      :version,
      :requested_by
    ])
    |> validate_required([:product_id, :output_type])
  end
end
