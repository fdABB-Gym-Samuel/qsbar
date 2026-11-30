#!/usr/bin/env bash
# Compare two smoke screenshots. Live values (clock, CPU %, memory %, meters)
# differ between runs by a few hundred pixels at most; a layout change moves
# whole tiles/pills and differs by thousands.
#
#   scripts/compare.sh <a.png> <b.png> [max_pixels=800]
#
# Prints the number of differing pixels; exits 1 if above the threshold.
set -euo pipefail
a=${1:?usage: compare.sh a.png b.png [max]}
b=${2:?usage: compare.sh a.png b.png [max]}
max=${3:-800}
n=$(magick "$a" "$b" -compose difference -composite -colorspace gray \
      -threshold 8% -format '%[fx:round(mean*w*h)]' info:)
echo "compare: $n differing pixels (max $max)"
[ "$n" -le "$max" ]
