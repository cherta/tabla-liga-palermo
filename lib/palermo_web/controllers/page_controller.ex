defmodule PalermoWeb.PageController do
  use PalermoWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
