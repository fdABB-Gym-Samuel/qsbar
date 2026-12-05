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


# 5. The example plugin: pill + tile share state; the root's IPC handler works.
#    The config is generated with the same Nix function the home-manager module uses.
nix build "$here#hello-plugin" --no-link
nix eval --json --impure --expr "
  let f = builtins.getFlake \"$here\"; sys = builtins.currentSystem; d = f.lib.defaults;
  # hello takes the battery slot (volume no longer widens into it)
    swap = t: if t.id == \"battery\" then t // { id = \"hello\"; }
      else if t.id == \"volume\" then builtins.removeAttrs t [ \"ifHidden\" ] else t;
    cfg = {
      bar = d.bar // { right = d.bar.right ++ [ \"hello\" ]; };
      dashboard = d.dashboard // { tiles = map swap d.dashboard.tiles; };
      plugins = [ { package = f.packages.\${sys}.hello-plugin; settings = { greeting = \"Hej\"; }; } ];
    };
    errors = f.lib.validate cfg;
  in if errors != [] then throw (toString errors) else f.lib.mkRuntimeConfig cfg" > "$out/hello.json"
IPC="hello bump" "$here/scripts/smoke.sh" bar "$out/hello" "$out/hello.json" >/dev/null || fail=1
expect_log "$out/hello/bar.log" 'hello plugin: count 1' "hello root IPC bump reached shared state"
IPC="hello bump" "$here/scripts/smoke.sh" dashboard "$out/hello" "$out/hello.json" >/dev/null || fail=1
expect_log "$out/hello/dashboard.log" 'hello plugin: tile settings greeting=Hej' "hello tile got its settings"
echo "inspect: $out/hello/bar.png (expect 'hi 1' after battery) and $out/hello/dashboard.png (expect a "Hej 1" tile)"


# 6. Wrong-typed values: defaults used there, warning logged, bar and dashboard unchanged.
for mode in bar dashboard; do
  "$here/scripts/regress.sh" "$ref" "$mode" "$out/wrongtypes-$mode" 50 "$cfg/wrong-types.json" || fail=1
  expect_log "$out/wrongtypes-$mode/new/$mode.log" 'catppuccin-bar: config has the wrong type at bar.right, dashboard.tiles, plugins' "wrong types warned ($mode)"
done


# 7. Contract properties exist before Component.onCompleted (plugins start work there).
expect_log "$out/hello/dashboard.log" 'hello plugin: root onCompleted greeting=Hej id=hello' "root has settings at onCompleted"
expect_log "$out/hello/dashboard.log" 'hello plugin: tile onCompleted greeting=Hej' "tile has settings at onCompleted"
if grep -q 'onCompleted greeting=undefined' "$out/hello/dashboard.log"; then echo "FAIL: a component saw undefined settings at onCompleted"; fail=1; fi


# 8–9. dev-config.json hot reload (needs a copy of the tree: dev-config.json
#      lives next to shell.qml). Uses the hello config from case 5.
tree="$out/hot-tree"
mkdir -p "$tree"
(cd "$here" && git ls-files -co --exclude-standard -z | xargs -0 cp --parents -t "$tree")
sed 's/"greeting":"Hej"/"greeting":"A"/' "$out/hello.json" > "$out/hello-A.json"
sed 's/"greeting":"Hej"/"greeting":"B"/' "$out/hello.json" > "$out/hello-B.json"

# 8. A plugin added while running appears, with its settings.
echo '{}' > "$tree/dev-config.json"
REPO="$tree" HOOK="cp '$out/hello-B.json' '$tree/dev-config.json'" IPC="hello bump" \
  "$here/scripts/smoke.sh" bar "$out/hot-add" >/dev/null || fail=1
expect_log "$out/hot-add/bar.log" 'hello plugin: pill onCompleted greeting=B' "plugin added live appears with its settings"
expect_log "$out/hot-add/bar.log" 'hello plugin: count 1' "plugin added live: its root runs"

# 9. Changing a plugin's settings while running reaches the live pill.
cp "$out/hello-A.json" "$tree/dev-config.json"
REPO="$tree" HOOK="cp '$out/hello-B.json' '$tree/dev-config.json'" \
  "$here/scripts/smoke.sh" bar "$out/hot-settings" >/dev/null || fail=1
expect_log "$out/hot-settings/bar.log" 'hello plugin: pill (settings|onCompleted) greeting=B' "settings change reaches the pill"
echo "inspect: $out/hot-add/bar.png (expect 'hi 1' at the right)"


# 10. Theme from config, applied at start and live (file edit; HM-style symlink swap + IPC reload).
red_at() { magick "$1" -format '%[fx:int(255*p{100,25}.r)] %[fx:int(255*p{100,25}.b)]\n' info:; }
expect_color() { # <png> <red|blue> <case>
  read -r r b < <(red_at "$1")
  if { [ "$2" = red ] && [ "$r" -gt 180 ] && [ "$b" -lt 80 ]; } || { [ "$2" = blue ] && [ "$b" -gt 180 ] && [ "$r" -lt 80 ]; }
  then echo "ok: $3 (r=$r b=$b)"; else echo "FAIL: $3 (r=$r b=$b, want $2)"; fail=1; fi
}
echo '{"theme":{"colors":{"base":"#ff0000"}}}' > "$out/theme-red.json"
echo '{"theme":{"colors":{"base":"#0000ff"}}}' > "$out/theme-blue.json"

cp "$out/theme-red.json" "$out/theme-live.json"
"$here/scripts/smoke.sh" bar "$out/theme-start" "$out/theme-live.json" >/dev/null || fail=1
expect_color "$out/theme-start/bar.png" red "theme colour applied at start"

cp "$out/theme-red.json" "$out/theme-live.json"
HOOK="cp '$out/theme-blue.json' '$out/theme-live.json'" \
  "$here/scripts/smoke.sh" bar "$out/theme-edit" "$out/theme-live.json" >/dev/null || fail=1
expect_color "$out/theme-edit/bar.png" blue "theme change applies live when the file is edited"

ln -sfn "$out/theme-red.json" "$out/theme-link.json"
HOOK="ln -sfn '$out/theme-blue.json' '$out/theme-link.json'; qs -p '$here' ipc call bar reload" \
  "$here/scripts/smoke.sh" bar "$out/theme-swap" "$out/theme-link.json" >/dev/null || fail=1
expect_color "$out/theme-swap/bar.png" blue "theme change applies after a symlink swap + ipc reload"

exit $fail
