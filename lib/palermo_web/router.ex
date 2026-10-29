defmodule PalermoWeb.Router do
  use PalermoWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {PalermoWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", PalermoWeb do
    get "/healthz", HealthController, :show
  end

  scope "/", PalermoWeb do
    pipe_through :browser

    get "/", PageController, :home
    # One segment only, so it cannot shadow /dev/* or /healthz.
    live "/:division", DivisionLive
  end

  # Other scopes may use custom stacks.
  # scope "/api", PalermoWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard in development
  if Application.compile_env(:palermo, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: PalermoWeb.Telemetry
    end
  end
end
