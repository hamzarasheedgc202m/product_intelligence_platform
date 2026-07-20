defmodule Pip.AI.Generators.StrategyGenerator do
  @moduledoc """
  AI Generator for Market Entry Strategy.

  Calls OpenAI GPT-4o with a structured prompt built from
  the product and its profile data.
  """

  require Logger

  @model Application.compile_env(:pip, [:openai, :model], "gpt-4o")

  @doc "Generates Market Entry Strategy for a product."
  def generate(product, profile) do
    prompt = build_prompt(product, profile)
    call_openai(prompt)
  end

  defp call_openai(prompt) do
    case OpenAI.chat_completion(
           model: @model,
           messages: [
             %{role: "system", content: system_prompt()},
             %{role: "user", content: prompt}
           ],
           response_format: %{type: "json_object"},
           temperature: 0.3
         ) do
      {:ok, %{choices: [%{message: %{content: json}} | _]} = response} ->
        content = Jason.decode!(json)
        usage = Map.get(response, :usage, %{})

        {:ok, content,
         %{
           model: @model,
           prompt_tokens: Map.get(usage, "prompt_tokens", 0),
           completion_tokens: Map.get(usage, "completion_tokens", 0)
         }}

      {:error, reason} ->
        Logger.error("StrategyGenerator API call failed", reason: inspect(reason))
        {:error, reason}
    end
  end

  defp system_prompt do
    """
    You are a senior product intelligence analyst for a Food & FMCG company in Saudi Arabia.
    Your analysis must be specific to the Saudi/GCC market and structured as valid JSON only.
    No markdown, no explanation outside the JSON structure.
    """
  end

  defp build_prompt(product, profile) do
    basic = profile.basic_info

    """
    Product: #{product.name}
    Brand: #{product.brand || "N/A"}
    Description: #{(basic && basic.product_description) || "N/A"}
    Target Market: #{(basic && basic.target_market) || "Saudi Arabia"}
    USPs: #{(basic && Enum.join(basic.unique_selling_points || [], ", ")) || "N/A"}

    Generate a comprehensive Market Entry Strategy for this product.
    Return as a well-structured JSON object.
    """
  end
end
