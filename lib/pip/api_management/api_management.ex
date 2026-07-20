defmodule Pip.APIManagement do
  @moduledoc """
  API Management Module - tracks API usage, rate limits, quotas, costs,
  and generates health dashboards for all API providers.
  """

  import Ecto.Query
  alias Pip.Repo
  alias Pip.Acquisition.Schemas.APIProvider
  alias Pip.APIManagement.{APIUsageLog, APIQuota}

  # -- API Providers --

  def list_api_providers(opts \\ []) do
    APIProvider
    |> filter_providers(opts)
    |> Repo.all()
  end

  def get_api_provider!(id), do: Repo.get!(APIProvider, id)

  def create_api_provider(attrs) do
    %APIProvider{}
    |> APIProvider.changeset(attrs)
    |> Repo.insert()
  end

  def update_api_provider(%APIProvider{} = provider, attrs) do
    provider
    |> APIProvider.changeset(attrs)
    |> Repo.update()
  end

  def delete_api_provider(%APIProvider{} = provider), do: Repo.delete(provider)

  def change_api_provider(%APIProvider{} = provider, attrs \\ %{}) do
    APIProvider.changeset(provider, attrs)
  end

  # -- Usage Logging --

  def log_api_usage(attrs) do
    %APIUsageLog{}
    |> APIUsageLog.changeset(attrs)
    |> Repo.insert()
  end

  def list_api_usage_logs(opts \\ []) do
    APIUsageLog
    |> order_by([l], desc: l.used_at)
    |> filter_usage_logs(opts)
    |> Repo.all()
  end

  def usage_count_today(provider_id) do
    today = Date.utc_today() |> Date.to_iso8601()

    APIUsageLog
    |> where([l], l.api_provider_id == ^provider_id)
    |> where([l], fragment("DATE(?)", l.used_at) == ^today)
    |> Repo.aggregate(:count)
  end

  def usage_count_this_month(provider_id) do
    {year, month, _} = Date.utc_today() |> Date.to_erl()

    APIUsageLog
    |> where([l], l.api_provider_id == ^provider_id)
    |> where(
      [l],
      fragment(
        "EXTRACT(YEAR FROM ?) = ? AND EXTRACT(MONTH FROM ?) = ?",
        l.used_at,
        ^year,
        l.used_at,
        ^month
      )
    )
    |> Repo.aggregate(:count)
  end

  def total_cost_today(provider_id) do
    today = Date.utc_today() |> Date.to_iso8601()

    APIUsageLog
    |> where([l], l.api_provider_id == ^provider_id)
    |> where([l], fragment("DATE(?)", l.used_at) == ^today)
    |> Repo.aggregate(:sum, :cost)
    |> then(fn
      nil -> Decimal.new(0)
      val -> val
    end)
  end

  def total_cost_this_month(provider_id) do
    {year, month, _} = Date.utc_today() |> Date.to_erl()

    APIUsageLog
    |> where([l], l.api_provider_id == ^provider_id)
    |> where(
      [l],
      fragment(
        "EXTRACT(YEAR FROM ?) = ? AND EXTRACT(MONTH FROM ?) = ?",
        l.used_at,
        ^year,
        l.used_at,
        ^month
      )
    )
    |> Repo.aggregate(:sum, :cost)
    |> then(fn
      nil -> Decimal.new(0)
      val -> val
    end)
  end

  def recent_errors(provider_id, limit \\ 10) do
    APIUsageLog
    |> where([l], l.api_provider_id == ^provider_id)
    |> where([l], not is_nil(l.error_message))
    |> order_by([l], desc: l.used_at)
    |> limit(^limit)
    |> Repo.all()
  end

  # -- Quota Management --

  def get_or_create_daily_quota(provider_id, connector_id) do
    today = Date.utc_today()
    period_start = DateTime.new!(today, ~T[00:00:00])
    period_end = DateTime.new!(today |> Date.add(1), ~T[00:00:00])

    case Repo.one(
           from q in APIQuota,
             where: q.api_provider_id == ^provider_id,
             where: q.connector_id == ^connector_id,
             where: q.period == :daily,
             where: q.period_start == ^period_start
         ) do
      nil ->
        provider = Repo.get!(APIProvider, provider_id)
        limit = provider.daily_limit || 1000

        %APIQuota{}
        |> APIQuota.changeset(%{
          api_provider_id: provider_id,
          connector_id: connector_id,
          period: :daily,
          limit_value: limit,
          used_value: 0,
          period_start: period_start,
          period_end: period_end
        })
        |> Repo.insert()

      quota ->
        {:ok, quota}
    end
  end

  def increment_quota(%APIQuota{} = quota) do
    new_used = quota.used_value + 1
    is_exceeded = new_used >= quota.limit_value

    quota
    |> APIQuota.changeset(%{used_value: new_used, is_exceeded: is_exceeded})
    |> Repo.update()
  end

  def quota_available?(provider_id, connector_id) do
    case get_or_create_daily_quota(provider_id, connector_id) do
      {:ok, quota} -> not quota.is_exceeded
      _ -> true
    end
  end

  # -- Dashboard Stats --

  def api_dashboard_stats do
    providers = Repo.all(APIProvider)

    %{
      total_providers: length(providers),
      active_providers: Enum.count(providers, &(&1.status == "active")),
      total_today_calls: providers |> Enum.map(&usage_count_today/1) |> Enum.sum(),
      total_month_calls: providers |> Enum.map(&usage_count_this_month/1) |> Enum.sum(),
      total_today_cost:
        providers |> Enum.map(&total_cost_today/1) |> Enum.reduce(Decimal.new(0), &Decimal.add/2),
      total_month_cost:
        providers
        |> Enum.map(&total_cost_this_month/1)
        |> Enum.reduce(Decimal.new(0), &Decimal.add/2),
      providers:
        Enum.map(providers, fn p ->
          %{
            id: p.id,
            name: p.name,
            status: p.status,
            daily_used: usage_count_today(p.id),
            daily_limit: p.daily_limit,
            monthly_used: usage_count_this_month(p.id),
            monthly_limit: p.monthly_limit,
            today_cost: total_cost_today(p.id),
            month_cost: total_cost_this_month(p.id)
          }
        end)
    }
  end

  # -- Rate Limit Check --

  def can_make_request?(provider_id, _connector_id) do
    provider = Repo.get!(APIProvider, provider_id)
    daily_ok = (provider.daily_limit || 999_999) > usage_count_today(provider_id)
    monthly_ok = (provider.monthly_limit || 999_999) > usage_count_this_month(provider_id)
    active = provider.status == "active"

    active and daily_ok and monthly_ok
  end

  defp filter_providers(query, []), do: query

  defp filter_providers(query, [{:status, status} | rest]) do
    query |> where([p], p.status == ^status) |> filter_providers(rest)
  end

  defp filter_providers(query, [_ | rest]), do: filter_providers(query, rest)

  defp filter_usage_logs(query, []), do: query

  defp filter_usage_logs(query, [{:api_provider_id, pid} | rest]) do
    query |> where([l], l.api_provider_id == ^pid) |> filter_usage_logs(rest)
  end

  defp filter_usage_logs(query, [{:status_code, code} | rest]) do
    query |> where([l], l.status_code == ^code) |> filter_usage_logs(rest)
  end

  defp filter_usage_logs(query, [_ | rest]), do: filter_usage_logs(query, rest)
end
