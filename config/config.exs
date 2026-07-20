# This file is responsible for configuring your application
# and its dependencies with the aid of the Config module.
#
# This configuration file is loaded before any dependency and
# is restricted to this project.

# General application configuration
import Config

config :pip,
  ecto_repos: [Pip.Repo],
  generators: [timestamp_type: :utc_datetime],
  include_recovery: true

# Configure the endpoint
config :pip, PipWeb.Endpoint,
  url: [host: "localhost"],
  adapter: Bandit.PhoenixAdapter,
  render_errors: [
    formats: [html: PipWeb.ErrorHTML, json: PipWeb.ErrorJSON],
    layout: false
  ],
  pubsub_server: Pip.PubSub,
  live_view: [signing_salt: "FY8EX2Ig"]

# Configure esbuild (the version is required)
config :esbuild,
  version: "0.25.4",
  pip: [
    args:
      ~w(js/app.js --bundle --target=es2022 --outdir=../priv/static/assets/js --external:/fonts/* --external:/images/* --alias:@=.),
    cd: Path.expand("../assets", __DIR__),
    env: %{"NODE_PATH" => [Path.expand("../deps", __DIR__), Mix.Project.build_path()]}
  ]

# Configure tailwind (the version is required)
config :tailwind,
  version: "4.1.12",
  pip: [
    args: ~w(
      --input=assets/css/app.css
      --output=priv/static/assets/css/app.css
    ),
    cd: Path.expand("..", __DIR__)
  ]

# Configure Elixir's Logger
config :logger, :default_formatter,
  format: "$time $metadata[$level] $message\n",
  metadata: [:request_id]

# Use Jason for JSON parsing in Phoenix
config :phoenix, :json_library, Jason

# ── Oban Background Jobs ──────────────────────────────────────────────────────
config :pip, Oban,
  repo: Pip.Repo,
  plugins: [
    # Prune completed/cancelled jobs older than 7 days
    {Oban.Plugins.Pruner, max_age: 60 * 60 * 24 * 7},
    # Cron jobs for scheduled tasks
    {Oban.Plugins.Cron,
     crontab: [
       # Check ERPNext connection health every hour
       {"0 * * * *", Pip.ERPIntegration.Workers.ERPSyncWorker, args: %{"health_check" => true}},
       # Nightly data acquisition sync at 2 AM UTC
       {"0 2 * * *", Pip.Acquisition.Worker.ScheduledSyncWorker}
     ]}
  ],
  queues: [
    # General-purpose jobs
    default: 10,
    # AI product intelligence workers (17 parallel + 3 sequential)
    analysis: 20,
    # Serial-ish to respect ERPNext rate limits
    erp_sync: 5,
    # AI generation jobs
    ai: 5,
    # Fast: email + in-app notifications
    notifications: 20,
    # Data acquisition pipeline (connectors, validation, normalization)
    acquisition: 10
  ]

# ── ExAws S3 (file storage) ───────────────────────────────────────────────────
config :ex_aws,
  json_codec: Jason,
  http_client: ExAws.Request.Hackney

# ── OpenAI (configured via runtime.exs, placeholder here) ────────────────────
config :openai,
  http_options: [recv_timeout: 60_000, timeout: 60_000]

# ── Market Research (Pakistan automated search) ───────────────────────────────
config :pip, :market_research, serper_api_key: System.get_env("SERPER_API_KEY")

# Import environment specific config. This must remain at the bottom
# of this file so it overrides the configuration defined above.
import_config "#{config_env()}.exs"
