#!/usr/bin/env bash
# Headless smoke test: run the bar inside a headless sway, screenshot it, and
# fail if the Quickshell log shows QML errors.
#
#   scripts/smoke.sh <bar|dashboard> <outdir> [config.json]
#
# Writes <outdir>/<mode>.png and <outdir>/<mode>.log.
# Env:
#   ALLOW=<regex>   error lines matching this are expected (not a failure)
#   HOOK="<cmd>"    run a shell command while the bar is up (then wait 1.5s)
#   IPC="<args>"    run `qs -p <repo> ipc call <args>` before the screenshot
#   WAIT=<seconds>  settle time before the screenshot (default 3)
#   RES=<WxH> SCALE=<n>  the headless output (default 1920x1080 at 1), e.g. a laptop panel
#
# Plugin smoke configs reference store paths: run `nix build .#hello-plugin`
# first so they exist.
#
# Needs sway, grim and quickshell on PATH (`nix develop` provides them).
set -euo pipefail

mode=${1:?usage: smoke.sh <bar|dashboard> <outdir> [config.json]}
outdir=${2:?usage: smoke.sh <bar|dashboard> <outdir> [config.json]}
config=${3:-}
here=$(cd "$(dirname "$0")/.." && pwd)
repo=${REPO:-$here}   # REPO=<dir> runs another checkout (scripts/regress.sh)
mkdir -p "$outdir"
outdir=$(cd "$outdir" && pwd)
[ -n "$config" ] && config=$(cd "$(dirname "$config")" && pwd)/$(basename "$config")

# A short runtime dir: Wayland socket paths must fit in sun_path (108 bytes).
base=${XDG_RUNTIME_DIR:-/tmp}
rt=$(mktemp -d "$base/qsb.XXXX")
trap 'kill "${sway_pid:-}" 2>/dev/null || true; rm -rf "$rt"' EXIT

log="$outdir/$mode.log"
png="$outdir/$mode.png"
rm -f "$log" "$png"

cat > "$rt/sway.cfg" <<EOF
output HEADLESS-1 resolution ${RES:-1920x1080} scale ${SCALE:-1} bg #11111b solid_color
default_border none
EOF

env -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u DISPLAY \
  XDG_RUNTIME_DIR="$rt" WLR_BACKENDS=headless WLR_RENDERER=pixman \
  WLR_LIBINPUT_NO_DEVICES=1 \
  sway -c "$rt/sway.cfg" >"$rt/sway.log" 2>&1 &
sway_pid=$!

# Wait for the compositor socket.
for _ in $(seq 50); do
  sock=$(find "$rt" -maxdepth 1 -name 'wayland-*' ! -name '*.lock' -print -quit)
  [ -n "$sock" ] && break
  sleep 0.1
done
[ -n "${sock:-}" ] || { cat "$rt/sway.log" >&2; echo "smoke: sway did not start" >&2; exit 2; }

export XDG_RUNTIME_DIR="$rt" WAYLAND_DISPLAY=$(basename "$sock") QT_QPA_PLATFORM=wayland QT_QUICK_BACKEND=software
export CATPPUCCIN_BAR_FORCE="$mode" TZ=UTC
export QML_IMPORT_PATH="$repo${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"
export QML2_IMPORT_PATH="$repo${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"   # searched first by Qt
unset HYPRLAND_INSTANCE_SIGNATURE

# Pin CPU/memory: SysInfo runs `sh -c "cat /proc/..."`, so a `cat` first on
# PATH serves a fixed snapshot of those files.
mkdir -p "$rt/bin"
real_cat=$(command -v cat)
cat > "$rt/bin/cat" <<EOF
#!/bin/sh
if [ "\$1" = /proc/stat ]; then exec "$real_cat" "$here/tests/fixtures/proc.txt"; fi
exec "$real_cat" "\$@"
EOF
chmod +x "$rt/bin/cat"
export PATH="$rt/bin:$PATH"
if [ -n "$config" ]; then export CATPPUCCIN_BAR_CONFIG="$config"; fi
# Qt Quick's software renderer: the headless pixman session has no OpenGL.
# The clock is live, so compare screenshots with scripts/compare.sh (masks it).
qs -p "$repo" >"$log" 2>&1 &
qs_pid=$!
sleep "${WAIT:-3}"

if [ -n "${HOOK:-}" ]; then
  bash -c "$HOOK" >>"$log" 2>&1 || echo "smoke: hook failed" >>"$log"
  sleep 1.5
fi

if [ -n "${IPC:-}" ]; then
  # shellcheck disable=SC2086
  qs -p "$repo" ipc call $IPC >>"$log" 2>&1 || echo "smoke: ipc call failed" >>"$log"
  sleep 0.5
fi

grim "$png"
kill "$qs_pid" 2>/dev/null || true
wait "$qs_pid" 2>/dev/null || true

pattern='ERROR|TypeError|ReferenceError|is not a type|module .* is not installed|smoke: ipc call failed|smoke: hook failed'
# The headless session has no PipeWire/DBus; those errors are environmental.
env_noise='pipewire context'
bad=$(grep -E "$pattern" "$log" | grep -Ev "$env_noise" || true)
if [ -n "${ALLOW:-}" ] && [ -n "$bad" ]; then bad=$(grep -Ev "$ALLOW" <<<"$bad" || true); fi
if [ -n "$bad" ]; then
  echo "smoke: errors in $log:" >&2
  echo "$bad" >&2
  exit 1
fi
echo "smoke: ok -> $png"
