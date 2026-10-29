# Gives imported clubs without a kit the one we know for them
# (priv/data/club_kits.json). Safe to run again: edited kits are kept.
#
#     mix run priv/repo/seeds.exs

for division <- Palermo.League.list_divisions!() do
  count = Palermo.League.Kits.fill_missing(division.id)
  IO.puts("#{division.name}: #{count} kits filled in")
end
