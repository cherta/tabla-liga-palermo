#!/usr/bin/env bash
# Usage: legacy/golden/run.sh record|replay
# record: fetches live CSVs into test/fixtures/liga_palermo and writes the
#         legacy scraper's output as the expected documents.
# replay: reruns the legacy scraper on the stored CSVs and checks its output
#         still equals the expected documents.
set -euo pipefail
mode=${1:?record or replay}
root=$(cd "$(dirname "$0")/../.." && pwd)
fixtures="$root/test/fixtures/liga_palermo"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

[ "$mode" = record ] && rm -rf "$fixtures" && mkdir -p "$fixtures"
(cd "$work" && FIXTURE_DIR="$fixtures" FIXTURE_MODE="$mode" \
  node --import "$root/legacy/golden/fetch-fixtures.mjs" "$root/legacy/scripts/update-data.mjs" >/dev/null)

minify() { node -e 'const d=JSON.parse(require("fs").readFileSync(0,"utf8")); delete d.updatedAt; delete d.source.discoveredPdfUrls; process.stdout.write(JSON.stringify(d)+"\n")' < "$1"; }

for pair in "serie-a:serie-a.json" "serie-b:league.json"; do
  name=${pair%%:*}; output="$work/src/data/${pair#*:}"
  if [ "$mode" = record ]; then
    minify "$output" > "$fixtures/expected-$name.json"
  else
    diff -q <(minify "$output") "$fixtures/expected-$name.json"
  fi
done
echo "$mode ok"
