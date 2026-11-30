#!/usr/bin/env bash
# Visual regression: render a reference commit and the working tree back to
# back (so the live clock shows the same minute) and compare the screenshots.
#
#   scripts/regress.sh <git-ref> <bar|dashboard> <outdir> [max_pixels=50] [config.json]
#
# The config (if any) is used for the working tree only.
# Writes <outdir>/ref/<mode>.png, <outdir>/new/<mode>.png and <outdir>/diff.png.
set -euo pipefail
ref=${1:?usage: regress.sh <ref> <mode> <outdir> [max] [config]}
mode=${2:?}
outdir=${3:?}
max=${4:-50}
config=${5:-}
here=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$outdir"
outdir=$(cd "$outdir" && pwd)

wt=$(mktemp -d "$outdir/ref-tree.XXXX")
trap 'git -C "$here" worktree remove --force "$wt" >/dev/null 2>&1 || rm -rf "$wt"' EXIT
git -C "$here" worktree add --detach "$wt" "$ref" >/dev/null 2>&1

for attempt in 1 2 3; do
  REPO="$wt" "$here/scripts/smoke.sh" "$mode" "$outdir/ref" >/dev/null
  t0=$(date +%H%M)
  "$here/scripts/smoke.sh" "$mode" "$outdir/new" ${config:+"$config"} >/dev/null
  t1=$(date +%H%M)
  [ "$t0" = "$t1" ] && break   # minute rolled over between shots: retry
done

magick "$outdir/ref/$mode.png" "$outdir/new/$mode.png" -compose difference -composite \
  -colorspace gray -threshold 8% "$outdir/diff.png"
"$here/scripts/compare.sh" "$outdir/ref/$mode.png" "$outdir/new/$mode.png" "$max"
