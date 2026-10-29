defmodule PalermoWeb.NotFoundError do
  @moduledoc "Raised for pages that do not exist; rendered as a 404."
  defexception message: "not found", plug_status: 404
end
