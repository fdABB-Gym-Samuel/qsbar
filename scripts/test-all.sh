#!/usr/bin/env bash
# Run every check: nix flake checks, then visual regression of both modes
# against a reference commit.
#
#   scripts/test-all.sh <git-ref> <outdir>
#
# Run inside `nix develop`.
set -euo pipefail
ref=${1:?usage: test-all.sh <git-ref> <outdir>}
outdir=${2:?usage: test-all.sh <git-ref> <outdir>}
here=$(cd "$(dirname "$0")/.." && pwd)

nix flake check "$here" 2>&1 | tail -1
"$here/scripts/regress.sh" "$ref" bar "$outdir/bar"
"$here/scripts/regress.sh" "$ref" dashboard "$outdir/dashboard"
echo "test-all: ok"
