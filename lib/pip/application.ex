defmodule Pip.Application do
  @moduledoc """
  OTP Application entry point for Product Intelligence Platform.

  ## Supervision Tree
  1. PipWeb.Telemetry     — metrics and observability
  2. Pip.Repo             — PostgreSQL connection pool
  3. DNSCluster           — distributed node discovery
  4. Phoenix.PubSub       — real-time pub/sub (LiveView + notifications)
  5. Finch                — HTTP connection pool (for Req + Swoosh)
  6. Oban                 — background job processing
     Queues:
       :default       (10) — general purpose
       :erp_sync       (5) — ERPNext sync (rate-limited)
       :ai             (3) — AI generation (rate-limited by OpenAI)
       :notifications (20) — email + in-app notifications
  7. PipWeb.Endpoint      — HTTP web server (Bandit)
  """

  use Application

  @impl true
  def start(_type, _args) do
    children =
      [
        # ── Observability ────────────────────────────────────────────
        PipWeb.Telemetry,

        # ── Database ─────────────────────────────────────────────────
        Pip.Repo,

        # ── Distributed Node Discovery ───────────────────────────────
        {DNSCluster, query: Application.get_env(:pip, :dns_cluster_query) || :ignore},

        # ── PubSub (LiveView real-time + notifications) ───────────────
        {Phoenix.PubSub, name: Pip.PubSub},

        # ── HTTP Connection Pool (for Req / Swoosh) ───────────────────
        {Finch, name: Pip.Finch},

        # ── Background Jobs ───────────────────────────────────────────
        # Queues: default, erp_sync, ai, notifications, analysis
        {Oban, Application.fetch_env!(:pip, Oban)},

        # Analysis Recovery - recovers stale analyses on startup and periodically
        # Skipped in test to avoid Ecto sandbox ownership conflicts

        # ── Web Server ────────────────────────────────────────────────
        PipWeb.Endpoint
      ] ++ recovery_children()

    opts = [strategy: :one_for_one, name: Pip.Supervisor]
    Supervisor.start_link(children, opts)
  end

  @impl true
  def config_change(changed, _new, removed) do
    PipWeb.Endpoint.config_change(changed, removed)
    :ok
  end

  defp recovery_children do
    if Application.get_env(:pip, :include_recovery, true) do
      [Pip.Analysis.Recovery]
    else
      []
    end
  end
end
