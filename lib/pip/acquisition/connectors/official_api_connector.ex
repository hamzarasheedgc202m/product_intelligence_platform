defmodule Pip.Acquisition.Connectors.OfficialAPIConnector do
  @moduledoc "Connector for official REST/GraphQL APIs with OAuth, JWT, API token auth."
  use Pip.Acquisition.Connector

  alias Pip.Secrets

  @impl true
  def init(config) do
    auth = decrypt_auth(config)

    state = %{
      base_url: config["base_url"] || config[:base_url],
      auth_type: config["auth_type"] || config[:auth_type] || "api_token",
      auth: auth,
      headers: config["headers"] || %{},
      rate_limit: config["rate_limit"] || 60,
      timeout: config["timeout"] || 30_000
    }

    {:ok, state}
  end

  @impl true
  def fetch(%{base_url: base_url} = state) do
    headers = build_headers(state)
    url = build_url(base_url, state)

    case Req.get(url, headers: headers, receive_timeout: state.timeout) do
      {:ok, %{status: 200, body: body}} ->
        items = extract_items(body)
        {:ok, items}

      {:ok, %{status: status}} ->
        {:error, "API returned status #{status}"}

      {:error, exception} ->
        {:error, "Request failed: #{Exception.message(exception)}"}
    end
  end

  @impl true
  def health(%{base_url: base_url} = state) do
    case Req.get(base_url, headers: build_headers(state), receive_timeout: 5000) do
      {:ok, %{status: status}} when status in 200..299 -> :ok
      {:ok, %{status: status}} -> {:error, "Health check returned #{status}"}
      {:error, _} -> {:error, "Health check failed"}
    end
  end

  defp build_headers(%{auth_type: "api_token", auth: %{"api_key" => key}}) do
    [{"Authorization", "Bearer #{key}"}]
  end

  defp build_headers(%{auth_type: "basic", auth: %{"username" => u, "password" => p}}) do
    encoded = Base.encode64("#{u}:#{p}")
    [{"Authorization", "Basic #{encoded}"}]
  end

  defp build_headers(%{auth_type: "oauth2", auth: %{"token" => token}}) do
    [{"Authorization", "Bearer #{token}"}]
  end

  defp build_headers(_), do: []

  defp build_url(base_url, %{auth: %{"query_param" => param, "api_key" => key}})
       when is_binary(param) do
    separator = if String.contains?(base_url, "?"), do: "&", else: "?"
    "#{base_url}#{separator}#{param}=#{key}"
  end

  defp build_url(base_url, _), do: base_url

  defp extract_items(body) when is_map(body) do
    body["data"] || body["items"] || body["results"] || body["products"] || [body]
  end

  defp extract_items(body) when is_list(body), do: body
  defp extract_items(_), do: []

  defp decrypt_auth(config) do
    case config do
      %{auth: %{"encrypted" => enc}} -> Secrets.decrypt_map(enc)
      %{auth: auth} when is_map(auth) -> auth
      _ -> %{}
    end
  end
end
