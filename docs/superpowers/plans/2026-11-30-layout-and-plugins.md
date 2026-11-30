# Configurable layout and plugins — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the Catppuccin Quickshell bar's top-bar items and dashboard grid configurable from Home Manager, and let external Nix packages ("plugins") add bar items, dashboard tiles and a per-shell root object.

**Architecture:** Nix turns Home Manager options into a JSON file. The bar's `Config` singleton reads that file at startup (falling back to `dev-config.json`, then `defaults.json`). The top bar and the dashboard grid are `Repeater`s of `Loader`s. Each loader resolves a reference (`"cpu"`, `"anki"`, `"anki/streak"`) to a QML file: built-ins through `builtins.json`, plugins through absolute paths that Nix writes into the config. The shared theme and widgets become the importable QML module `CatppuccinBar`. Pure layout logic lives in `layout.mjs` (tested with node), and validation lives in `nix/lib.nix` (tested with `lib.runTests`).

**Tech Stack:** Quickshell 0.3.0 (Qt 6 QML), Hyprland, Nix flakes, Home Manager, Node (for tests only), headless sway + grim (for smoke screenshots only).

**Spec:** `docs/superpowers/specs/2026-11-29-layout-and-plugins-design.md`

## Global Constraints

- With no new configuration, the top bar is pixel-identical to today. The dashboard is visually equivalent, including the clock and volume widening when Bluetooth or the battery is absent.
- The morph mechanism in `modules/Bar.qml` is kept: the overlay surface has a fixed size, and only the inner `card` animates.
- No generated QML. Nix emits JSON only.
- Defaults live in exactly one file, `defaults.json`, which both Nix (`lib.importJSON`) and QML read.
- The env var that points at the config is `CATPPUCCIN_BAR_CONFIG`.
- Plugin metadata lives in `passthru.catppuccinBarPlugin = { id; qmlModule; barItems ? {}; tiles ? {}; root ? null; runtimeInputs ? []; }`. Plugin ids match `^[a-z0-9-]+$`.
- Plugin QML modules install to `$out/lib/qt-6/qml/<qmlModule>/`. The bar's own module installs to `$out/lib/qt-6/qml/CatppuccinBar/`.
- References: `"<builtin>"`, `"<pluginId>"` (= the plugin's `default`), `"<pluginId>/<name>"`.
- Built-ins: `clock cpu memory network bluetooth volume battery`, each with both a bar form and a tile form.
- Dashboard tiles are mouse-only. The overlay never takes keyboard focus.
- `live development` keeps working: `nix develop` then `qs -p .`, with hot reload.
- Version becomes `0.2.0`.
- Work on branch `layout-and-plugins`. Commit messages end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **A plugin file that is missing or fails to compile.** The slot stays empty, an error naming the plugin and file is logged, and the rest of the bar renders. Owner: Task 6 (smoke case `broken-plugin`).
2. **`dev-config.json` that is invalid JSON or missing keys.** The bar logs it and uses `defaults.json` for whatever is missing. It never shows a blank bar. Owner: Task 6 (smoke case `bad-json`, plus the node test `mergeConfig fills missing keys`).
3. **A hidden tile becoming visible again** (a Bluetooth adapter appears). The neighbour shrinks back to its normal geometry. Owner: Task 3 (node test `tileRect reverts when tile visible`).
4. **The same plugin item in both the bar and the dashboard, on several monitors.** Every instance shows the same shared state (from the plugin's singleton). Owner: Task 7 (the hello plugin's counter shows the same value in pill and tile in the smoke screenshot).
5. **A reference whose plugin provides no form of that kind** (a tile-only plugin listed in the bar), in a dev config that Nix never validated. `resolveRef` returns `null`, the slot is skipped and a warning is logged. Owner: Task 3 (node test) and Task 6 (the loader logs it).

---

### Task 1: Headless smoke harness and baseline screenshots

Quickshell needs a Wayland compositor, so the bar can't be launched from a plain sandbox shell. This task adds a script that runs it inside headless sway and screenshots it, and records today's look as the baseline that later tasks diff against.

**Files:**
- Create: `scripts/smoke.sh`
- Create: `tests/baseline/bar.png`, `tests/baseline/dashboard.png` (generated)
- Modify: `modules/Bar.qml:34` (the `expanded` property)
- Modify: `flake.nix` (devShell packages: `sway grim imagemagick nodejs`)

**Interfaces:**
- Produces: `scripts/smoke.sh <mode> <outdir> [dev-config.json]`, where `mode` is `bar` or `dashboard`. It writes `<outdir>/<mode>.png` and `<outdir>/<mode>.log` and exits non-zero if the log contains a line matching `ERROR|TypeError|ReferenceError|is not a type|module .* is not installed`. Any later task can run it.
- Produces: env var `CATPPUCCIN_BAR_FORCE` (`bar` or `dashboard`), which overrides `expanded`. It's only used for tests and development.

- [ ] **Step 1: Add the force override.** In `Bar.qml`, `expanded` becomes `force === "dashboard" ? true : force === "bar" ? false : <current expression>`, where `force` is `Quickshell.env("CATPPUCCIN_BAR_FORCE") ?? ""`.
- [ ] **Step 2: Write `scripts/smoke.sh`.** It starts sway with `WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1`, using a temp config that sets `output HEADLESS-1 resolution 1920x1080` and execs `qs -p <repo>`. Set `CATPPUCCIN_BAR_FORCE=<mode>`, and when a 3rd arg is given, `CATPPUCCIN_BAR_CONFIG=<arg>`. Sleep 3s, `grim` the output, kill sway, then grep the log as described in Interfaces. Use `set -euo pipefail`.
- [ ] **Step 3: Record the baselines.**
  Run: `nix develop -c scripts/smoke.sh bar tests/baseline && nix develop -c scripts/smoke.sh dashboard tests/baseline`
  Expected: exit 0. Both PNGs show today's bar and today's dashboard. Check them by eye against the screenshot in the request. If headless sway can't run in this environment, stop and report it: Tasks 2–7 rely on this harness.
- [ ] **Step 4: Commit** `scripts/smoke.sh`, the baselines, `Bar.qml` and `flake.nix` with the message `test: headless smoke harness and baselines`.

### Task 2: `CatppuccinBar` QML module

**Files:**
- Create: `CatppuccinBar/qmldir`
- Move (`git mv`) into `CatppuccinBar/`: everything in `config/` (except `qmldir`), everything in `components/`, and `modules/WifiMenu.qml`
- Delete: `config/qmldir`, plus the empty `config/` and `components/` directories
- Modify: every QML file that has `import "../config"`, `import "../components"` or `import "../modules"`. Replace those lines with `import CatppuccinBar`. Files inside `CatppuccinBar/` drop them entirely (same-directory types resolve implicitly).
- Modify: `flake.nix` (install the module, add import paths, and a `qmllint` check)

**Interfaces:**
- Produces: `import CatppuccinBar` exposes the singletons `Theme PopupManager SysInfo NetInfo HyprSpecial AudioService BluetoothService` and the types `Tile StatTile Pill DetailPopup PopupRow Meter Spinner Separator CpuPopup MemPopup NetworkPopup BluetoothPopup VolumePopup BatteryPopup WifiMenu`, all at version `1.0`. The qmldir's first line is `module CatppuccinBar`.
- Produces: the package installs to `$out/lib/qt-6/qml/CatppuccinBar/`. The wrapper prefixes the import path with `$out/lib/qt-6/qml`. The devShell's `shellHook` exports the same variable pointing at `$PWD`.

- [ ] **Step 1: Find the import-path variable.** Create the module and the qmldir, then run `QML_IMPORT_PATH=$PWD scripts/smoke.sh bar /tmp/x`. If you see `module "CatppuccinBar" is not installed`, retry with `QML2_IMPORT_PATH`. Use whichever works everywhere below, and note it in a comment in `flake.nix`.
- [ ] **Step 2: Update imports and the flake.** In `installPhase`, also copy `CatppuccinBar/` to `$out/lib/qt-6/qml/CatppuccinBar`, and add `--prefix <VAR> : $out/lib/qt-6/qml` to the wrapper. Add `checks.<system>.qmllint`: a `runCommand` that runs `qmllint -I ${quickshell}/lib/qt-6/qml -I ${./.}` over `shell.qml modules/*.qml CatppuccinBar/*.qml` and fails on warnings of category `import`.
- [ ] **Step 3: Verify nothing changed.**
  Run: `nix flake check && nix develop -c scripts/smoke.sh bar /tmp/t2 && nix develop -c scripts/smoke.sh dashboard /tmp/t2 && compare -metric AE /tmp/t2/bar.png tests/baseline/bar.png null: && compare -metric AE /tmp/t2/dashboard.png tests/baseline/dashboard.png null:`
  Expected: all exit 0, and both AE values are `0`. (The clock tile shows the time, so set `TZ=UTC` and `faketime` in `smoke.sh` if the screenshots differ only in the digits. That's allowed as part of this step.)
- [ ] **Step 4: Commit** with the message `refactor: extract CatppuccinBar QML module`.

### Task 3: Pure layout logic (`layout.mjs`)

**Files:**
- Create: `CatppuccinBar/layout.mjs`
- Create: `tests/layout.test.mjs`
- Modify: `flake.nix` (add `checks.<system>.layout`, which runs `node --test tests/`)

**Interfaces (all exported functions, all pure):**
- `mergeConfig(defaults: object, user: object|null) -> object`: a deep merge in which arrays from `user` replace those in `defaults`. If `user` is null or not an object, it returns `defaults`.
- `resolveRef(ref: string, kind: "bar"|"tile", builtins: object, plugins: object[]) -> {url: string, pluginId: string, settings: object} | null`. `builtins` looks like `{"cpu": {"bar": "<url>", "tile": "<url>"}, ...}`. `plugins` looks like `[{id, barItems:{name:url}, tiles:{name:url}, root, settings}]`. Built-ins get `pluginId: ""` and `settings: {}`.
- `cellSize(grid) -> {w: number, h: number}`, with `cellW = (width - (columns - 1) * gap) / columns`, and the same for height.
- `tileRect(tile, grid, hiddenIds: string[]) -> {x, y, width, height}`. This applies `tile.ifHidden` when `ifHidden.tile` is in `hiddenIds`, so the omitted `col`, `row`, `w` and `h` fields keep the tile's own values. It uses `x = col * (cellW + gap)` and `width = w * cellW + (w - 1) * gap`, and the same for `y`/`height`.

- [ ] **Step 1: Write the failing tests** in `tests/layout.test.mjs` with `node:test` and `assert/strict`:
  - `mergeConfig fills missing keys`: `mergeConfig({bar:{left:[],center:["clock"]}}, {bar:{left:["cpu"]}})` deep-equals `{bar:{left:["cpu"],center:["clock"]}}`. Also `mergeConfig(d, null)` returns `d`, and `mergeConfig(d, "garbage")` returns `d`.
  - `resolveRef builtin`: `resolveRef("cpu","bar",B,[])` returns `{url:B.cpu.bar, pluginId:"", settings:{}}`.
  - `resolveRef plugin default and named`: with plugin `{id:"anki", barItems:{default:"/a.qml"}, tiles:{streak:"/s.qml"}, settings:{x:1}}`, `"anki"`/`"bar"` returns `/a.qml` with `settings {x:1}` and `pluginId "anki"`, and `"anki/streak"`/`"tile"` returns `/s.qml`.
  - `resolveRef missing kind returns null`: `"anki"`/`"tile"` (no default tile) returns `null`, as do `"nope"` and `"anki/zzz"`.
  - `cellSize default`: the grid `{width:380,height:380,columns:12,rows:10,gap:10}` gives `w ≈ 22.5` and `h = 29`.
  - `tileRect basic`: on that grid, `{col:8,row:0,w:4,h:4}` gives `x = 8*(22.5+10) = 260`, `width = 4*22.5+30 = 120`, `y = 0` and `height = 4*29+30 = 146`.
  - `tileRect ifHidden applies`: `{id:"volume",col:0,row:7,w:6,h:3,ifHidden:{tile:"battery",w:12}}` with `["battery"]` gives `width = 380`.
  - `tileRect reverts when tile visible`: the same tile with `[]` gives `width = 6*22.5+50 = 185`.
- [ ] **Step 2: Run** `nix develop -c node --test tests/`. Expected: FAIL (module not found).
- [ ] **Step 3: Implement** the four functions in `layout.mjs`. Make sure it has no imports, so QML can load it with `import "layout.mjs" as Layout`.
- [ ] **Step 4: Run** `nix develop -c node --test tests/ && nix flake check`. Expected: all pass.
- [ ] **Step 5: Commit** with the message `feat: pure layout logic with tests`.

### Task 4: Defaults, built-in table and Nix validation library

**Files:**
- Create: `defaults.json`, which holds exactly the spec's default `bar` and `dashboard` blocks (including both `ifHidden` entries) plus `"plugins": []`
- Create: `builtins.json`, as `{"clock":{"bar":"builtins/ClockItem.qml","tile":"builtins/ClockTile.qml"}, ...}` for all 7 built-ins. Paths are relative to the shell directory.
- Create: `nix/lib.nix`
- Create: `nix/tests.nix`
- Modify: `flake.nix` (`lib = import ./nix/lib.nix { lib = nixpkgs.lib; }` merged with `mkPlugin`; add `checks.<system>.nix-lib`)

**Interfaces (`nix/lib.nix` returns this attrset):**
- `defaults` = `lib.importJSON ../defaults.json`
- `builtinKinds` = `lib.mapAttrs (_: v: { bar = v ? bar; tile = v ? tile; }) (lib.importJSON ../builtins.json)`
- `pluginMeta :: derivation -> attrs` returns `pkg.passthru.catppuccinBarPlugin` and throws `"catppuccin-bar: package <name> is not a bar plugin (no passthru.catppuccinBarPlugin)"` if it's missing.
- `validate :: { bar, dashboard, plugins } -> [ string ]` returns error messages, one per problem. `plugins` is a list of `{ package; settings; }`. Each message starts with `catppuccin-bar: ` and names the offending entry. It checks every rule in the spec's "Evaluation-time validation" section.
- `mkRuntimeConfig :: { bar, dashboard, plugins } -> attrs` produces the JSON-ready config. Each plugin becomes `{ id; settings; barItems = { name = "${pkg}/lib/qt-6/qml/${qmlModule}/${file}"; }; tiles = …; root = <abs path or null>; }`.
- `mkPlugin` (needs `pkgs`, so it's exposed as `lib.mkPlugin = pkgs: { pname, version ? "0.1.0", src, id, qmlModule, barItems ? {}, tiles ? {}, root ? null, runtimeInputs ? [] }: drv`) copies `src` to `$out/lib/qt-6/qml/${qmlModule}` and sets the passthru.

- [ ] **Step 1: Write the failing tests** in `nix/tests.nix` as a `lib.runTests` attrset. Fake plugins are plain attrsets `{ name = "p"; passthru.catppuccinBarPlugin = …; }`, which is enough because `pluginMeta` only reads passthru. One test per case, each expecting a list containing exactly the message substring:
  - `testDefaultsValid`: `validate defaults` gives `[]`.
  - `testOverlap`: two tiles at `col 0 row 0 w 2 h 2` and `col 1 row 1 w 2 h 2` give a message containing `overlap` and both ids.
  - `testOutOfBounds`: `col 10 w 4` on 12 columns gives `out of bounds`.
  - `testZeroSpan`: `w = 0` gives `span`.
  - `testUnknownRef`: `bar.right = ["nope"]` gives `unknown item "nope"`.
  - `testWrongKind`: a plugin with only `barItems.default`, referenced as a dashboard tile, gives `has no tile`.
  - `testDuplicatePluginId`: two plugins with id `x` give `duplicate plugin id "x"`.
  - `testPluginShadowsBuiltin`: plugin id `cpu` gives `collides with built-in`.
  - `testDuplicateRefInSection`: `right = ["cpu" "cpu"]` gives `twice`.
  - `testIfHiddenUnknown`: `ifHidden.tile = "nope"` gives `ifHidden`.
  - `testIfHiddenOverlap`: an `ifHidden` geometry that covers a third tile gives `ifHidden` and that tile's id.
  - `testIfHiddenOk`: the default volume/battery case gives `[]`.
  - `testRuntimeConfigPaths`: `mkRuntimeConfig` on a fake plugin gives `barItems.default == "${pkg}/lib/qt-6/qml/Mod/Pill.qml"`.

  `checks.<system>.nix-lib` = `pkgs.runCommand` that fails, printing `builtins.toJSON failures`, when `runTests` returns non-empty.
- [ ] **Step 2: Run** `nix flake check`. Expected: FAIL (lib functions missing).
- [ ] **Step 3: Implement** `nix/lib.nix`. Overlaps: expand each tile to a set of `"col,row"` cell strings and intersect.
- [ ] **Step 4: Run** `nix flake check`. Expected: PASS.
- [ ] **Step 5: Commit** with the message `feat: defaults, built-in table and nix validation`.

### Task 5: Split built-ins into item and tile files

**Files:**
- Create in `builtins/`: `ClockItem.qml` (from `modules/Clock.qml`), `CpuItem.qml` and `MemoryItem.qml` (from `ResourceMonitor.qml`), `NetworkItem.qml`, `BluetoothItem.qml`, `VolumeItem.qml` (from `AudioIndicator.qml`), `BatteryItem.qml`, plus `ClockTile.qml CpuTile.qml MemoryTile.qml NetworkTile.qml BluetoothTile.qml VolumeTile.qml BatteryTile.qml` cut out of `modules/Dashboard.qml`
- Delete: `modules/Clock.qml modules/ResourceMonitor.qml modules/NetworkIndicator.qml modules/BluetoothIndicator.qml modules/AudioIndicator.qml modules/BatteryIndicator.qml`
- Modify: `modules/Bar.qml` (the right-hand `RowLayout` uses the new item files, with separators still hand-placed for now), `modules/Dashboard.qml` (keeps its bento math but instantiates the tile files)

**Interfaces:**
- Consumes: `import CatppuccinBar` (Task 2).
- Produces: every file in `builtins/` declares `property var settings: ({})`, `property var screen: null`, `property bool expanded: false` and `property string pluginId: ""`. This is the item/tile contract that Task 6's loaders assign. Bar items keep `implicitWidth`/`implicitHeight` from `Pill`. Tiles fill their parent. `BluetoothTile` and `BatteryTile` set `visible` from service availability, as today.

- [ ] **Step 1: Move the code.** No behaviour changes.
- [ ] **Step 2: Verify the look.** Run the Task 2 Step 3 compare commands with outdir `/tmp/t5`. Expected: AE `0` for both.
- [ ] **Step 3: Commit** with the message `refactor: split built-ins into item and tile files`.

### Task 6: Config singleton, configurable top bar and dashboard grid

**Files:**
- Create: `CatppuccinBar/Config.qml` (singleton, added to the qmldir)
- Create: `modules/BarSection.qml`, `modules/DashboardGrid.qml`, `modules/SlotLoader.qml`
- Create: `dev-config.example.json`, a copy of `defaults.json` with a comment key `"_comment": "copy to dev-config.json"`
- Create: `tests/smoke-configs/broken-plugin.json`, `tests/smoke-configs/bad-json.json`
- Modify: `modules/Bar.qml` (use `BarSection` ×3 and `DashboardGrid`, and take the card size from `Config.dashboard.width/height` instead of `Theme.expandSize`), `CatppuccinBar/Theme.qml` (remove `expandSize` and `tileGap`), `.gitignore` (add `dev-config.json`)
- Delete: `modules/Dashboard.qml`

**Interfaces:**
- Consumes: `Layout.mergeConfig/resolveRef/tileRect` (Task 3), `defaults.json`/`builtins.json` (Task 4), and the contract properties (Task 5).
- Produces `Config`: `readonly property var bar`, `dashboard`, `plugins` and `builtins` (built-in urls made absolute with `Quickshell.shellPath(...)`), and `function resolve(ref: string, kind: string) -> object|null` (a thin wrapper over `Layout.resolveRef`). It reads `CATPPUCCIN_BAR_CONFIG`, falling back to `shellPath("dev-config.json")` and then `null`, through a `FileView` with `blockLoading: true`. Parse errors are logged with `console.error("catppuccin-bar: …")` and treated as `null`. The result is `Layout.mergeConfig(defaults, user)`.
- Produces `SlotLoader { ref; kind; screen; expanded }`: it calls `Config.resolve`, and if that returns `null` it does `console.warn` and stays inactive. Otherwise it calls `setSource(url, {settings, pluginId})`, then in `onLoaded` binds `screen` and `expanded` onto the item when the item has those properties. A `Loader.Error` status logs `catppuccin-bar: failed to load <ref> from <url>`. It exposes `readonly property bool shown: status === Loader.Ready && item && item.visible`.
- Produces `BarSection { refs: list<string>; screen; expanded }`: a `RowLayout` with a `Repeater` of `SlotLoader`s, which shows a `Separator` before each item that is `shown` and has an earlier `shown` sibling.
- Produces `DashboardGrid { screen; expanded }`: a `Repeater` over `Config.dashboard.tiles`. It computes `hiddenIds` (the tiles whose `SlotLoader.shown` is false) and positions each tile with `Layout.tileRect`, using `Behavior`s on `x/y/width/height` with `Theme.anim`.

- [ ] **Step 1: Write the smoke configs.** `broken-plugin.json` adds plugin `{id:"ghost", barItems:{default:"/nonexistent/Ghost.qml"}, tiles:{}, root:null, settings:{}}` with `bar.right` = defaults + `"ghost"`. `bad-json.json` contains `{ this is not json`.
- [ ] **Step 2: Implement** `Config`, `SlotLoader`, `BarSection`, `DashboardGrid` and the `Bar.qml` changes. The overlay `implicitHeight` uses `Config.dashboard.height` where it used `bar.sq`. Center the card using `width` and `height` separately.
- [ ] **Step 3: Check the defaults still look right.** Run the Task 2 Step 3 compare commands with outdir `/tmp/t6`. Expected: bar AE `0`. Dashboard AE may be non-zero, because grid proportions differ slightly from the old bento math. Tune the default grid numbers in `defaults.json` until a by-eye comparison of `/tmp/t6/dashboard.png` with the baseline shows the same arrangement. Then re-record `tests/baseline/dashboard.png` and note it in the commit message.
- [ ] **Step 4: Run the Review Focus cases.**
  `scripts/smoke.sh bar /tmp/t6b tests/smoke-configs/broken-plugin.json`: the log has `failed to load ghost` (allow that line, and make `smoke.sh` accept an `ALLOW=` regex for expected errors). The screenshot matches the baseline bar.
  `scripts/smoke.sh bar /tmp/t6c tests/smoke-configs/bad-json.json`: the log has `catppuccin-bar:` and a parse error. The screenshot matches the baseline bar.
- [ ] **Step 5: Run** `nix flake check`. Expected: PASS. Then commit with the message `feat: config-driven top bar and dashboard grid`.

### Task 7: Plugin roots and the example plugin

**Files:**
- Modify: `shell.qml` (instantiate plugin roots once)
- Create: `examples/hello-plugin/qmldir` (`module HelloBar`, `singleton HelloState 1.0 HelloState.qml`, `HelloPill 1.0 HelloPill.qml`, `HelloTile 1.0 HelloTile.qml`, `HelloRoot 1.0 HelloRoot.qml`)
- Create: `examples/hello-plugin/{HelloState,HelloPill,HelloTile,HelloRoot}.qml`
- Create: `tests/smoke-configs/hello.json` (generated in the step below)
- Modify: `flake.nix` (`packages.<system>.hello-plugin` built with `self.lib.mkPlugin pkgs { … }`)

**Interfaces:**
- Consumes: `Config.plugins` (Task 6) and `mkPlugin`/`mkRuntimeConfig` (Task 4).
- Produces: in `shell.qml`, an `Instantiator` over `Config.plugins.filter(p => p.root)`. Each delegate does `Qt.createComponent(p.root)` and then `createObject(shellRoot, { settings: p.settings, pluginId: p.id })`. Errors are logged as in `SlotLoader`.
- The hello plugin: `HelloState.count` (int) is incremented by a click on the pill or the tile. The pill shows `"hi " + HelloState.count`, and the tile shows `settings.greeting + " " + HelloState.count`. `HelloRoot` contains `IpcHandler { target: "hello"; function bump(): void { HelloState.count++ } }`.

- [ ] **Step 1: Write the plugin and the root instantiation.**
- [ ] **Step 2: Generate `tests/smoke-configs/hello.json`.** Use `nix eval --json` of `self.lib.mkRuntimeConfig` with `bar.right = defaults ++ ["hello"]`, a dashboard tile `hello` at a free cell (shrink `battery` to make room), and `settings.greeting = "你好"`. Commit the generated JSON. Its store paths need `nix build .#hello-plugin` first, so the step documents that command at the top of `smoke.sh`'s usage text.
- [ ] **Step 3: Smoke test.** Run `scripts/smoke.sh dashboard /tmp/t7 tests/smoke-configs/hello.json`, then `scripts/smoke.sh bar /tmp/t7 tests/smoke-configs/hello.json`. Expected: exit 0. The dashboard shows a `你好 0` tile, and the bar shows `hi 0` after the battery item. While the bar case runs, `qs ipc call hello bump` succeeds, which shows the root loaded. Add this as an optional `IPC=` hook in `smoke.sh` that runs before the screenshot, and expect `hi 1`.
- [ ] **Step 4: Run** `nix flake check`, then commit with the message `feat: plugin roots and example hello plugin`.

### Task 8: Home Manager options, wrapper, docs and version

**Files:**
- Modify: `flake.nix`: the `homeManagerModules.default` options and config, `version = "0.2.0"`, `checks.<system>.hm-eval`
- Modify: `README.md`

**Interfaces:**
- Consumes: `self.lib.{defaults, validate, mkRuntimeConfig, pluginMeta}` (Task 4).
- Produces these options under `programs.catppuccinBar`:
  - `bar.{left,center,right}`: `listOf str`, defaults from `defaults.json`.
  - `dashboard.{width,height,columns,rows,gap}`: `int`.
  - `dashboard.tiles`: `listOf (submodule { id: str; col,row,w,h: int; ifHidden: nullOr (submodule { tile: str; col,row,w,h: nullOr int }) })`.
  - `plugins`: `listOf (submodule { package: package; settings: attrsOf anything = {}; })`.
  - `finalPackage`: read-only, the wrapped package.
- Produces `config`: `assertions = map (m: { assertion = false; message = m; }) (validate …)`. `finalPackage` = `pkgs.symlinkJoin` of `cfg.package` with `wrapProgram $out/bin/catppuccin-bar --set CATPPUCCIN_BAR_CONFIG ${writeText "catppuccin-bar.json" (toJSON (mkRuntimeConfig …))} --prefix <importVar> : <each plugin>/lib/qt-6/qml --prefix PATH : <makeBinPath runtimeInputs>`. Use `finalPackage` in `home.packages` and in `ExecStart`.

- [ ] **Step 1: Write the failing check.** `checks.<system>.hm-eval` evaluates the HM module with `lib.evalModules` plus stub option declarations for `home.packages`, `fonts.fontconfig.enable`, `systemd.user.services` and `assertions` (`attrsOf anything`/`listOf anything`). There are two cases: defaults with the hello plugin (`finalPackage` builds, and its wrapper script contains `CATPPUCCIN_BAR_CONFIG`), and an overlapping tile config (`assertions` contains a failing entry with `overlap`).
- [ ] **Step 2: Run** `nix flake check`. Expected: FAIL.
- [ ] **Step 3: Implement** the options and config.
- [ ] **Step 4: Run** `nix flake check`. Expected: PASS.
- [ ] **Step 5: Test against the user's real NixOS config.**
  Run, in a scratch clone of `github:fdABB-Gym-Samuel/nixos`: `nix eval .#nixosConfigurations.<host>.config.home-manager.users.xilch.home.path.drvPath --override-input quickshell-bar path:/home/xilch/projects/qsbar` for each host in `hosts/`.
  Expected: it evaluates with no config changes. Find the actual attr path for the HM user in its `flake.nix` first.
- [ ] **Step 6: Update the README.** Cover the new options (the spec's example block), a "Writing a plugin" section (`mkPlugin`, the passthru fields, the item/tile/root contract and its four properties, that the stable API is `Theme`, `PopupManager` and the UI components while services are internal, and that tiles are mouse-only), the `dev-config.json` workflow, and `CATPPUCCIN_BAR_FORCE`. Include a proposed snippet for the user's `home-modules/qsbar.nix`.
- [ ] **Step 7: Commit** with the message `feat: home-manager options for layout and plugins (v0.2.0)`.
