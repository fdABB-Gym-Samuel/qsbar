#!/usr/bin/env bash
# Review-focus smoke cases: a bar that keeps working with bad input.
#   tests/smoke-cases.sh <ref> <outdir>     (inside `nix develop`)
set -euo pipefail
ref=${1:?usage: smoke-cases.sh <ref> <outdir>}
out=${2:?usage: smoke-cases.sh <ref> <outdir>}
here=$(cd "$(dirname "$0")/.." && pwd)
cfg=$here/tests/smoke-configs
fail=0
expect_log() { # <logfile> <regex> <case>
  if grep -Eq "$2" "$1"; then echo "ok: $3"; else echo "FAIL: $3 (no /$2/ in $1)"; fail=1; fi
}

# 1. A plugin whose file is missing: slot empty, error logged, bar unchanged.
ALLOW='failed to load ghost|Ghost.qml' "$here/scripts/regress.sh" "$ref" bar "$out/broken" 50 "$cfg/broken-plugin.json" || fail=1
expect_log "$out/broken/new/bar.log" 'catppuccin-bar: failed to load ghost' "broken plugin logged"

# 2. Invalid JSON: logged, defaults used, bar unchanged.
ALLOW='catppuccin-bar: .*config' "$here/scripts/regress.sh" "$ref" bar "$out/badjson" 50 "$cfg/bad-json.json" || fail=1
expect_log "$out/badjson/new/bar.log" 'catppuccin-bar: .*(parse|JSON)' "bad json logged"

# 3. A tile-only plugin referenced in the bar: skipped with a warning.
"$here/scripts/regress.sh" "$ref" bar "$out/tileonly" 50 "$cfg/tile-only.json" || fail=1
expect_log "$out/tileonly/new/bar.log" 'catppuccin-bar: nothing provides "notile" as a bar item' "tile-only ref warned"


# 4. A custom layout takes effect (must differ from the reference).
for mode in bar dashboard; do
  if "$here/scripts/regress.sh" "$ref" "$mode" "$out/custom-$mode" 50 "$cfg/custom-layout.json" >/dev/null; then
    echo "FAIL: custom layout ($mode) looks identical to the reference"; fail=1
  else
    echo "ok: custom layout ($mode) differs from the reference (inspect $out/custom-$mode/new/$mode.png)"
  fi
done

exit $fail
