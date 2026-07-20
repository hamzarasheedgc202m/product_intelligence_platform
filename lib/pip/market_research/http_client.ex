defmodule Pip.MarketResearch.HttpClient do
  @moduledoc """
  HTTP client for Pakistan market research using Req.
  """

  require Logger

  @user_agent "PIP-MarketResearch/1.0 (Pakistan FMCG Intelligence; +https://pip.local)"

  @doc "GET request with standard headers and timeout."
  def get(url, opts \\ [])

  def get(url, opts) when is_binary(url) and url != "" do
    req_opts =
      [
        headers: default_headers(opts),
        receive_timeout: Keyword.get(opts, :timeout, 12_000),
        retry: :transient,
        max_retries: Keyword.get(opts, :max_retries, 1)
      ]
      |> maybe_redirect(Keyword.get(opts, :follow_redirects, true))

    case Req.get(url, req_opts) do
      {:ok, %{status: status, body: body}} when status in 200..299 ->
        {:ok, body}

      {:ok, %{status: status, body: body}} ->
        Logger.warning("HTTP #{status} for #{url}")
        {:error, {:http_error, status, truncate(body)}}

      {:error, reason} ->
        Logger.warning("HTTP failed for #{url}: #{inspect(reason)}")
        {:error, reason}
    end
  end

  def get("", _opts), do: {:error, :empty_url}
  def get(nil, _opts), do: {:error, :empty_url}

  @doc "POST form request (DuckDuckGo HTML search uses POST)."
  def post_form(url, form, opts \\ []) when is_binary(url) and url != "" do
    req_opts =
      [
        headers: default_headers(opts),
        form: form,
        receive_timeout: Keyword.get(opts, :timeout, 12_000),
        retry: :transient,
        max_retries: 1
      ]
      |> maybe_redirect(true)

    case Req.post(url, req_opts) do
      {:ok, %{status: status, body: body}} when status in 200..299 ->
        {:ok, body}

      {:ok, %{status: status, body: body}} ->
        {:error, {:http_error, status, truncate(body)}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  @doc "POST JSON request."
  def post_json(url, body, opts \\ []) when is_binary(url) and url != "" do
    headers =
      default_headers(opts) ++
        [{"content-type", "application/json"} | Keyword.get(opts, :headers, [])]

    case Req.post(url, json: body, headers: headers, receive_timeout: 20_000) do
      {:ok, %{status: status, body: body}} when status in 200..299 ->
        {:ok, body}

      {:ok, %{status: status, body: body}} ->
        {:error, {:http_error, status, truncate(body)}}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp default_headers(opts) do
    [{"user-agent", Keyword.get(opts, :user_agent, @user_agent)}]
  end

  defp maybe_redirect(opts, true), do: Keyword.put(opts, :redirect, true)
  defp maybe_redirect(opts, _), do: opts

  defp truncate(body) when is_binary(body), do: String.slice(body, 0, 500)
  defp truncate(body), do: inspect(body)
end
