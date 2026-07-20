import Config

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :pip, Pip.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: "pip_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :pip, PipWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "5LNnsm2aH27zyveJ3N3JK2GY7uPcntsjSiBOQ6EOjDrlsrNSsQYnOQ/GGKtzA8rN",
  server: false

# Print only warnings and errors during test
config :logger, level: :warning

# Initialize plugs at runtime for faster test compilation
config :phoenix, :plug_init_mode, :runtime

# Enable helpful, but potentially expensive runtime checks
config :phoenix_live_view,
  enable_expensive_runtime_checks: true

# Sort query params output of verified routes for robust url comparisons
config :phoenix,
  sort_verified_routes_query_params: true

# Oban — manual mode so jobs are inserted but not auto-executed in tests
config :pip, Oban, testing: :manual

# Disable recovery GenServer in test to avoid Ecto sandbox ownership conflicts
config :pip, include_recovery: false
