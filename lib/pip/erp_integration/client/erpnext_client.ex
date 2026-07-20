defmodule Pip.ERPIntegration.Client.ERPNextClient do
  @moduledoc """
  HTTP client for ERPNext REST API.

  Uses Req with automatic retry and authentication.
  All credentials come from runtime config (never hardcoded).
  """

  require Logger

  @doc "Creates an Item in ERPNext."
  def create_item(payload) do
    config = get_config()

    Req.post(
      "#{config.base_url}/api/resource/Item",
      json: payload,
      headers: [
        {"Authorization", "token #{config.api_key}:#{config.api_secret}"},
        {"Content-Type", "application/json"}
      ],
      retry: :transient,
      max_retries: 3
    )
    |> handle_response()
  end

  @doc "Updates an existing Item in ERPNext."
  def update_item(item_code, payload) do
    config = get_config()

    Req.put(
      "#{config.base_url}/api/resource/Item/#{item_code}",
      json: payload,
      headers: [
        {"Authorization", "token #{config.api_key}:#{config.api_secret}"}
      ],
      retry: :transient,
      max_retries: 3
    )
    |> handle_response()
  end

  @doc "Checks if ERPNext API is reachable."
  def health_check do
    config = get_config()

    case Req.get("#{config.base_url}/api/method/ping",
           headers: [{"Authorization", "token #{config.api_key}:#{config.api_secret}"}],
           receive_timeout: 5_000
         ) do
      {:ok, %{status: 200}} -> :ok
      {:ok, resp} -> {:error, "Unexpected status: #{resp.status}"}
      {:error, reason} -> {:error, inspect(reason)}
    end
  end

  defp handle_response({:ok, %{status: status, body: body}}) when status in 200..201 do
    {:ok, body}
  end

  defp handle_response({:ok, %{status: status, body: body}}) do
    Logger.error("ERPNext API error", status: status, body: inspect(body))
    {:error, "ERPNext returned #{status}: #{inspect(body)}"}
  end

  defp handle_response({:error, reason}) do
    Logger.error("ERPNext connection error", reason: inspect(reason))
    {:error, inspect(reason)}
  end

  defp get_config do
    Application.get_env(:pip, :erpnext, %{})
    |> then(fn config ->
      %{
        base_url: Map.get(config, :base_url, "http://localhost:8000"),
        api_key: Map.get(config, :api_key, ""),
        api_secret: Map.get(config, :api_secret, "")
      }
    end)
  end
end
