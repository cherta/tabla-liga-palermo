defmodule Palermo.Application do
  # See https://elixir.hexdocs.pm/Application.html
  # for more information on OTP Applications
  @moduledoc false

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      PalermoWeb.Telemetry,
      Palermo.Repo,
      {Oban, Application.fetch_env!(:palermo, Oban)},
      {DNSCluster, query: Application.get_env(:palermo, :dns_cluster_query) || :ignore},
      {Phoenix.PubSub, name: Palermo.PubSub},
      # Start a worker by calling: Palermo.Worker.start_link(arg)
      # {Palermo.Worker, arg},
      # Start to serve requests, typically the last entry
      PalermoWeb.Endpoint
    ]

    # See https://elixir.hexdocs.pm/Supervisor.html
    # for other strategies and supported options
    opts = [strategy: :one_for_one, name: Palermo.Supervisor]
    Supervisor.start_link(children, opts)
  end

  # Tell Phoenix to update the endpoint configuration
  # whenever the application is updated.
  @impl true
  def config_change(changed, _new, removed) do
    PalermoWeb.Endpoint.config_change(changed, removed)
    :ok
  end
end
