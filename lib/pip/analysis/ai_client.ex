defmodule Pip.Analysis.AIClient do
  @moduledoc """
  HTTP client for OpenAI API — used by all 15 analysis workers.

  Reads OPENAI_API_KEY fresh on every call (never cached), so the key
  can be set in Application config or environment variable at any time.

  Uses `Req` (already a dep) instead of the `openai` Elixir library to
  avoid the GenServer startup caching bug where nil keys get stuck.
  """

  require Logger

  @openai_url "https://api.openai.com/v1/chat/completions"
  @model "gpt-4o-mini"
  @max_tokens 3000
  @temperature 0.2
  @timeout_ms 120_000

  @system_prompt """
  You are a senior Pakistani market research AI with deep expertise in Pakistani consumer
  markets, e-commerce (Daraz, Metro, Naheed, Carrefour Pakistan), FMCG, food & organic
  products, supply chains, and business intelligence.

  You always focus on Pakistan as the primary market. You provide realistic, data-driven
  estimates based on actual Pakistani market conditions, prices in PKR, local brands,
  and consumer behavior patterns. Current year: 2025.

  CRITICAL: Always respond with ONLY valid JSON. No markdown, no code fences, no
  explanations — just a single valid JSON object.
  """

  @doc """
  Sends a prompt to OpenAI and parses the response as JSON.
  Returns `{:ok, map}` or `{:error, reason}`.
  """
  def ask_json(prompt) when is_binary(prompt) do
    case get_api_key() do
      nil ->
        Logger.error(
          "AIClient: OPENAI_API_KEY is not set. Configure it in config/dev.exs or set the environment variable."
        )

        {:error, "OpenAI API key not configured. Please set OPENAI_API_KEY."}

      api_key ->
        body = %{
          model: @model,
          messages: [
            %{role: "system", content: @system_prompt},
            %{role: "user", content: prompt}
          ],
          max_tokens: @max_tokens,
          temperature: @temperature,
          response_format: %{type: "json_object"}
        }

        call_openai(api_key, body)
    end
  end

  # ── Private ──────────────────────────────────────────────────────────────────

  defp get_api_key do
    # 1. Application config (set in dev.exs or runtime.exs)
    # 2. Direct pip config
    # 3. Environment variable (read fresh every call)
    Application.get_env(:openai, :api_key) ||
      Application.get_env(:pip, :openai_api_key) ||
      System.get_env("OPENAI_API_KEY")
  end

  defp call_openai(api_key, body) do
    result =
      Req.post(@openai_url,
        json: body,
        headers: [
          {"Authorization", "Bearer #{api_key}"},
          {"Content-Type", "application/json"}
        ],
        receive_timeout: @timeout_ms,
        connect_options: [timeout: 30_000]
      )

    case result do
      {:ok, %{status: 200, body: %{"choices" => [%{"message" => %{"content" => content}} | _]}}} ->
        parse_json(content)

      {:ok, %{status: 200, body: response}} ->
        Logger.warning("AIClient: Unexpected OpenAI response shape: #{inspect(response)}")
        {:error, :unexpected_response}

      {:ok, %{status: 401}} ->
        Logger.error("AIClient: OpenAI 401 Unauthorized — check your API key")
        {:error, "Invalid OpenAI API key"}

      {:ok, %{status: 429}} ->
        Logger.warning("AIClient: OpenAI 429 rate limit hit, will retry")
        {:error, :rate_limited}

      {:ok, %{status: status, body: body}} ->
        Logger.error("AIClient: OpenAI HTTP #{status}: #{inspect(body)}")
        {:error, "OpenAI HTTP #{status}"}

      {:error, %{reason: reason}} ->
        Logger.error("AIClient: HTTP request failed: #{inspect(reason)}")
        {:error, inspect(reason)}

      {:error, reason} ->
        Logger.error("AIClient: Request error: #{inspect(reason)}")
        {:error, inspect(reason)}
    end
  rescue
    e ->
      Logger.error(
        "AIClient raised: #{Exception.message(e)}\n#{Exception.format_stacktrace(__STACKTRACE__)}"
      )

      {:error, Exception.message(e)}
  end

  defp parse_json(content) when is_binary(content) do
    cleaned =
      content
      |> String.replace(~r/```json\s*/i, "")
      |> String.replace(~r/```\s*/, "")
      |> String.trim()

    case Jason.decode(cleaned) do
      {:ok, map} ->
        {:ok, map}

      {:error, reason} ->
        Logger.error("AIClient: JSON parse failed: #{inspect(reason)}")
        Logger.debug("AIClient: Raw content: #{String.slice(cleaned, 0, 500)}")
        {:error, {:json_parse_failed, reason}}
    end
  end
end
