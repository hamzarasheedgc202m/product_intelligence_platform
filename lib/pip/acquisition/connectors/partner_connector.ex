defmodule Pip.Acquisition.Connectors.PartnerConnector do
  @moduledoc "Connector for partner integrations and B2B data exchange."
  use Pip.Acquisition.Connector

  alias Pip.Secrets

  @impl true
  def init(config) do
    auth =
      case config do
        %{auth: %{"encrypted" => enc}} -> Secrets.decrypt_map(enc)
        %{auth: auth} when is_map(auth) -> auth
        _ -> %{}
      end

    state = %{
      partner_id: config["partner_id"] || config[:partner_id],
      base_url: config["base_url"] || config[:base_url],
      auth_type: config["auth_type"] || "api_token",
      auth: auth,
      webhook_url: config["webhook_url"],
      data_format: config["data_format"] || "json",
      timeout: config["timeout"] || 30_000
    }

    {:ok, state}
  end

  @impl true
  def fetch(%{base_url: base_url} = state) do
    url = "#{base_url}/products"
    headers = build_auth_headers(state)

    case Req.get(url, headers: headers, receive_timeout: state.timeout) do
      {:ok, %{status: 200, body: body}} ->
        items = normalize_partner_data(body, state)
        {:ok, items}

      {:ok, %{status: status}} ->
        {:error, "Partner API returned #{status}"}

      {:error, exception} ->
        {:error, "Partner API request failed: #{Exception.message(exception)}"}
    end
  end

  @impl true
  def health(%{base_url: base_url} = state) do
    url = "#{base_url}/health"
    headers = build_auth_headers(state)

    case Req.get(url, headers: headers, receive_timeout: 5000) do
      {:ok, %{status: status}} when status in 200..299 -> :ok
      _ -> {:error, "Partner API unreachable"}
    end
  end

  defp build_auth_headers(%{auth_type: "api_token", auth: %{"api_key" => key}}) do
    [{"Authorization", "Bearer #{key}"}]
  end

  defp build_auth_headers(%{auth_type: "basic", auth: %{"username" => u, "password" => p}}) do
    [{"Authorization", "Basic #{Base.encode64("#{u}:#{p}")}"}]
  end

  defp build_auth_headers(%{auth: %{"headers" => headers}}), do: headers
  defp build_auth_headers(_), do: []

  defp normalize_partner_data(body, _state) when is_map(body) do
    body["products"] || body["items"] || body["data"] || body["results"] || [body]
  end

  defp normalize_partner_data(body, _) when is_list(body), do: body
  defp normalize_partner_data(_, _), do: []
end
