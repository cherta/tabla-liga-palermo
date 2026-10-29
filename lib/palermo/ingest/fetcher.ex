defmodule Palermo.Ingest.Fetcher do
  @moduledoc "Fetches published sheets. Google redirects published CSVs, which Req follows."

  def get(url) do
    options =
      Keyword.merge(
        [url: url, receive_timeout: 15_000, max_retries: 2, decode_body: false],
        Application.get_env(:palermo, __MODULE__, [])[:req_options] || []
      )

    case Req.get(options) do
      {:ok, %Req.Response{status: 200, body: body}} -> {:ok, body}
      {:ok, %Req.Response{status: status}} -> {:error, {:http_status, url, status}}
      {:error, exception} -> {:error, {:request_failed, url, exception}}
    end
  end
end
