import Config

config :palermo, Oban, testing: :manual
config :palermo, :scrape_on_boot, false
config :palermo, Palermo.League.Board, cache: false

config :palermo, Palermo.Ingest.Fetcher,
  req_options: [plug: {Req.Test, Palermo.Ingest.Fetcher}, retry: false]

config :ash,
  policies: [show_policy_breakdowns?: true],
  keyset_signing_secret: "AmtYfCwqRQkSNLykIfZc5rvJESRAQYwSLAHF9pE6B4o",
  disable_async?: true

# Configure your database
#
# The MIX_TEST_PARTITION environment variable can be used
# to provide built-in test partitioning in CI environment.
# Run `mix help test` for more information.
config :palermo, Palermo.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "127.0.0.1",
  port: String.to_integer(System.get_env("ENCARGADO_POSTGRES_DATABASE_PORT", "5432")),
  database: "palermo_test#{System.get_env("MIX_TEST_PARTITION")}",
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: System.schedulers_online() * 2

# We don't run a server during test. If one is required,
# you can enable the server option below.
config :palermo, PalermoWeb.Endpoint,
  http: [ip: {127, 0, 0, 1}, port: 4002],
  secret_key_base: "X7EnG4trd5FsskGd2MwHUGieG22OVCkM2ztiHZaBan/ffipo9kZPWWxf7G94Qt5j",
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
