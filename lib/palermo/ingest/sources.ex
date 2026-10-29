defmodule Palermo.Ingest.Sources do
  @moduledoc """
  The league's published Google Sheets, per division. Every division's sheet
  shares the same tab ids; one extra sheet per team adds scorer details.
  """

  @results_gid "1110485064"
  @apertura_standings_gid "491172477"
  @season_standings_gid "75535354"

  @divisions [
    %{
      slug: "serie-a",
      name: "Serie A",
      season: 2026,
      page_url: "https://www.ligapalermo.org/serie-a-2026/",
      sheet_id:
        "2PACX-1vSPb8Ia3rZxeGNy1FD123YL8-C1YKZeQR2S26j1boqLNXMlGv4cGl7G06snghUenXICkXNi3IYlfAVY",
      match_detail_sources: []
    },
    %{
      slug: "serie-b",
      name: "Serie B",
      season: 2026,
      page_url: "https://www.ligapalermo.org/serie-b-2026/",
      sheet_id:
        "2PACX-1vSdAJR-xfu56IvAEhKLWretxCs4W6BFtbuUPa9eJyqFmyjwRcnSc7ipcJwmixnXm3AONshXgSPTDkPk",
      match_detail_sources: [
        %{
          category: "2018",
          team: "EXPLORADORES",
          csv_url:
            "https://docs.google.com/spreadsheets/d/1gPjQsQ9osjcg6xvxCIJhHLHP1ZCeehnIDuShvmRcOvg/export?format=csv&gid=409624493"
        }
      ]
    }
  ]

  def divisions, do: @divisions

  def find(slug), do: Enum.find(@divisions, &(&1.slug == slug))

  def fetch!(slug), do: find(slug) || raise(ArgumentError, "unknown division #{inspect(slug)}")

  def csv_urls(division) do
    %{
      results: sheet_url(division, @results_gid, "csv"),
      apertura_standings: sheet_url(division, @apertura_standings_gid, "csv"),
      season_standings: sheet_url(division, @season_standings_gid, "csv")
    }
  end

  def pdf_urls(division) do
    %{
      results: sheet_url(division, @results_gid, "pdf"),
      apertura_standings: sheet_url(division, @apertura_standings_gid, "pdf"),
      season_standings: sheet_url(division, @season_standings_gid, "pdf")
    }
  end

  defp sheet_url(division, gid, format) do
    "https://docs.google.com/spreadsheets/d/e/#{division.sheet_id}/pub?gid=#{gid}&single=true&output=#{format}"
  end
end
