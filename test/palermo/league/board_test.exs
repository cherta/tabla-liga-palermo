defmodule Palermo.League.BoardTest do
  use ExUnit.Case, async: true

  alias Palermo.League.Board

  test "relays imports to open pages" do
    Phoenix.PubSub.subscribe(Palermo.PubSub, Board.topic("serie-a"))

    Phoenix.PubSub.broadcast(
      Palermo.PubSub,
      Palermo.Ingest.topic("serie-a"),
      {:official_updated, "serie-a"}
    )

    assert_receive {:board_updated, "serie-a"}
  end
end
