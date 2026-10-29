defmodule Palermo.LigaPalermoFixtures do
  @moduledoc """
  Sheet CSVs recorded from the league with `legacy/golden/run.sh record`, and
  the legacy scraper's output for them.
  """

  @dir Path.expand("../fixtures/liga_palermo", __DIR__)

  def manifest, do: @dir |> Path.join("manifest.json") |> File.read!() |> Jason.decode!()

  def body!(url) do
    case Map.fetch!(manifest(), url) do
      nil -> ""
      file -> File.read!(Path.join(@dir, file))
    end
  end

  def expected!(slug),
    do: @dir |> Path.join("expected-#{slug}.json") |> File.read!() |> Jason.decode!()

  @doc "A Req.Test stub serving recorded bodies by full URL."
  def stub_sheets(name) do
    Req.Test.stub(name, fn conn ->
      url = "#{conn.scheme}://#{conn.host}#{conn.request_path}?#{conn.query_string}"

      case Map.fetch(manifest(), url) do
        {:ok, _} -> Plug.Conn.send_resp(conn, 200, body!(url))
        :error -> Plug.Conn.send_resp(conn, 404, "")
      end
    end)
  end
end
