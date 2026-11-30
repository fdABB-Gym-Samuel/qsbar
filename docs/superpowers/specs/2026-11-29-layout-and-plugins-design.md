# Configurable layout and plugins for the Catppuccin bar

Status: design, awaiting approval · 2026-11-29

## Why

The bar is getting a flashcard plugin (an Anki review tile and pill, built in a
separate repo). The owner doesn't want plugin code living in the bar repo, and
wants the bar to be modular in general: anyone should be able to write a plugin
that adds a bar item or a dashboard tile, and configure it from Home Manager,
without touching this repo. While opening the bar up, the owner also wants to
configure *which* items show, *in what order*, and *where and how big* dashboard
tiles are — today all of that is hardcoded in `modules/Bar.qml` and
`modules/Dashboard.qml`.

This is project 1 of 3. Project 2 is the Anki plugin (own repo, built against
the plugin API defined here). Project 3 is moving the user's NixOS config to
Stylix for theming. Neither is in scope here, but the plugin API must be good
enough for project 2 (see "What the Anki plugin will need").

## Goals

- Bar layout configured from Home Manager: ordered lists of items for the
  `left`, `center` and `right` sections of the top bar.
- Dashboard layout configured from Home Manager as a **grid**: column and row
  count, and per tile a position (`col`, `row`) and span (`w`, `h`).
- A plugin system: a plugin is a Nix package, added in Home Manager with its
  own settings, that can provide bar items, dashboard tiles and a once-per-shell
  root object (for windows, IPC handlers, background services).
- Built-in widgets (clock, cpu, memory, network, bluetooth, volume, battery) use
  the same item/tile contract as plugins. There are no special cases in the
  layout code for built-ins.
- Plugins import the bar's theme and building blocks (`Theme`, `Tile`,
  `StatTile`, `Pill`, `DetailPopup`, `PopupManager`, …) so they match
  automatically.
- Bad configuration (overlapping tiles, tiles off the grid, unknown item names,
  duplicate plugin ids) fails at Home Manager evaluation with a clear message.

## Non-goals

- The Anki plugin itself (project 2).
- Stylix / changing where the palette comes from (project 3). `Theme.qml`
  stays the source of design tokens.
- Per-monitor layouts. Every monitor gets the same layout.
- Runtime/drag-and-drop layout editing. Layout is declared in Nix.
- General auto-reflow of the grid. A hidden tile leaves an empty cell unless
  a neighbour opts in to taking its space with `ifHidden` (see below). The
  owner's view: gaps are the config author's responsibility; `ifHidden` exists
  so the defaults can match today's behaviour.
- Keyboard input in dashboard tiles. Tiles are mouse-only; the overlay keeps
  no keyboard focus (grabbing focus whenever the workspace is empty would fight
  Hyprland). Plugins that need keys (the Anki review: Space, 1–4) do it in
  their own window opened from the tile/pill or via an `IpcHandler` keybind.

## Anti-goals (would be a failure even if it works)

- Users with no new configuration see a different bar. With defaults, the top
  bar must be identical to today and the dashboard visually equivalent.
- Plugins need a fork or a patch of the bar repo to work.
- The bar–dashboard morph regresses (jitter, surface resizing). The existing
  "fixed overlay surface, only the inner card animates" approach in `Bar.qml`
  must be kept.
- Generated QML. Nix produces data (JSON), not code.

## Constraints

- Quickshell on Hyprland, Wayland. Packaged with a flake; consumed by the
  user's NixOS config (`github:fdABB-Gym-Samuel/nixos`,
  `home-modules/qsbar.nix`) via `homeManagerModules.default`, launched from
  Hyprland `exec-once` (`catppuccin-bar`), not systemd.
- Live development must still work: `nix develop` then `qs -p .` with hot
  reload.

## Approaches considered

1. **Separate widget process next to the dashboard.** Rejected: duplicates the
   empty-workspace logic, can't move in sync with the morph, and doesn't give
   other people a way to add tiles.
2. **Plugin system + configurable layout in the bar (chosen).** The bar gains
   a generic plugin mechanism. Plugins and built-ins share one contract; the
   layout is data.
3. **Put the Anki widget directly in the bar repo.** Rejected by the owner:
   out of scope for a bar.

Within approach 2, two ways to describe the dashboard were considered:

- **Rows** (each row a height weight, tiles with width weights) — easier to
  edit, but no tile can span rows.
- **Grid** (columns × rows, tiles with position and span) — **chosen by the
  owner**: any bento layout, at the cost of managing coordinates by hand.

And two ways to get configuration from Nix to QML:

- **Nix writes a JSON file; the bar reads it at startup (chosen).** Plugin
  packages are put on the QML import path by the launcher wrapper.
- Nix generates QML (an `Items.qml` that instantiates plugins). Rejected: hard
  to debug, and loses hot reload in development.

## Design

### Configuration (Home Manager)

New options under `programs.catppuccinBar` (existing `enable`, `package`,
`installFonts`, `systemd.enable` stay):

```nix
programs.catppuccinBar = {
  bar = {
    left   = [ ];
    center = [ "clock" ];
    right  = [ "cpu" "memory" "network" "bluetooth" "volume" "battery" ];
  };

  dashboard = {
    width = 380; height = 380;   # px of the expanded card
    columns = 12; rows = 10;     # cell size derives from these and `gap`
    gap = 10;                    # px between tiles (Theme.tileGap today)
    tiles = [
      { id = "clock";     col = 0; row = 0; w = 8; h = 4;
        ifHidden = { tile = "bluetooth"; w = 12; }; }
      { id = "bluetooth"; col = 8; row = 0; w = 4; h = 4; }
      { id = "cpu";       col = 0; row = 4; w = 4; h = 3; }
      { id = "memory";    col = 4; row = 4; w = 4; h = 3; }
      { id = "network";   col = 8; row = 4; w = 4; h = 3; }
      { id = "volume";    col = 0; row = 7; w = 6; h = 3;
        ifHidden = { tile = "battery"; w = 12; }; }
      { id = "battery";   col = 6; row = 7; w = 6; h = 3; }
    ];
  };

  plugins = [
    { package = inputs.anki-bar.packages.${system}.default;
      settings = { decks = [ "Mandarin::HSK1" ]; newPerDay = 20; }; }
  ];
};
```

The values above are the defaults (plugins default to `[ ]`). The default
dashboard approximates today's bento proportions (today: clock 64 % / bluetooth
36 % on top, three equal tiles in the middle, two halves at the bottom; rows
≈ 36 / 34 / 30 %). The builder may adjust the default grid so it looks as
close to today as possible.

Note: the earlier conversation sketched a `cellSize` option. This design uses
`width`/`height` + `columns`/`rows` instead (cell size derived), so the card's
overall size stays a single, obvious knob and non-square dashboards are easy.
Builder's/owner's call if they prefer `cellSize`.

**Item references.** A bar entry or tile `id` is a string naming something a
built-in or plugin provides:
- `"cpu"` — built-in.
- `"anki"` — the plugin with id `anki`, its default bar item / tile.
- `"anki/streak"` — a named extra item or tile of plugin `anki`, for plugins
  that provide more than one.

The same plugin item may appear in both the bar and the dashboard. The same
reference may not appear twice in one section or twice in the dashboard.

**`ifHidden`.** Optional on a tile: `{ tile = "<id>"; col?; row?; w?; h?; }`.
While the named tile is hidden (its component has `visible: false` or failed to
load), this tile uses the given geometry; omitted fields keep the normal value.
The defaults use it to reproduce today's behaviour (clock widens when there's
no Bluetooth adapter, volume widens when there's no battery). One `ifHidden`
per tile.

**Separators** in the top bar are drawn automatically between visible items;
they're not configured. (Today `Separator` is hand-placed with
`visible:` bindings; that logic moves into the section layout.)

### Evaluation-time validation (Nix assertions)

Each with a message naming the offending entry:
- tile out of bounds (`col + w > columns`, `row + h > rows`, negatives, zero
  spans);
- overlapping tiles;
- unknown reference (not a built-in, not provided by a configured plugin —
  possible at eval time because plugins declare what they provide in
  `passthru`, see below);
- reference to an item in the dashboard that has no tile form, or in the bar
  that has no bar form;
- duplicate plugin ids; plugin id colliding with a built-in name;
- `ifHidden` naming a tile that isn't in the dashboard, or whose alternate
  geometry is out of bounds or overlaps any cell other than this tile's and
  the named tile's own cells.

### Plugin packages

A plugin is any derivation with `passthru.catppuccinBarPlugin`:

```nix
passthru.catppuccinBarPlugin = {
  id = "anki";                       # unique, [a-z0-9-]+
  qmlModule = "AnkiBar";             # QML module URI the package ships
  barItems = { default = "AnkiPill.qml"; };      # name -> file in the module
  tiles    = { default = "AnkiTile.qml"; };
  root     = "AnkiRoot.qml";         # optional, instantiated once per shell
};
```

The package installs its QML module at `$out/lib/qt-6/qml/<qmlModule>/`
(with a `qmldir`), so it can contain singletons for shared state (e.g. an Anki
service used by both the pill and the tile). The bar's launcher prepends every
plugin's `$out/lib/qt-6/qml` to `QML_IMPORT_PATH` (builder to verify which
variable Quickshell honours — `QML_IMPORT_PATH` vs `QML2_IMPORT_PATH`). Plugins
may also need runtime programs on `PATH`; they declare them as
`passthru.catppuccinBarPlugin.runtimeInputs = [ … ]` and the wrapper adds
them.

Since plugin metadata lives in `passthru`, the HM module reads it at
evaluation time without import-from-derivation.

The flake exposes a helper, `lib.mkPlugin`, that builds a plugin derivation
from a source directory and the metadata above, so plugin authors don't have
to repeat the install layout.

### The bar's own QML module

`config/` and the reusable parts of `components/` become an importable QML
module, `CatppuccinBar`, installed at
`$out/lib/qt-6/qml/CatppuccinBar/` and on the import path both in the wrapper
and in `nix develop`. It exports at least: `Theme`, `PopupManager`,
`Tile`, `StatTile`, `Pill`, `DetailPopup`, `PopupRow`, `Meter`, `Spinner`,
`Separator`. Internal code imports it the same way plugins do (no more
`import "../config"`), so it can't drift from what plugins see.

The services (`SysInfo`, `NetInfo`, `AudioService`, `BluetoothService`,
`HyprSpecial`) also move into the module; plugins may use them, but they are
not promised as stable API. The stable plugin API is: the module's UI
components and `Theme`/`PopupManager`, plus the item/tile contract below.
Document this in the README.

### Item and tile contract

Every bar item and tile component — built-in or plugin — is loaded through a
`Loader` from a file URL and receives these properties (declared as
`required property` or plain `property` by the component as it needs):

| Property    | Type    | Meaning |
|-------------|---------|---------|
| `settings`  | var     | The plugin's `settings` attrset as JSON (built-ins get `{}` for now) |
| `screen`    | var     | The `ShellScreen` the bar is on |
| `expanded`  | bool    | Whether this monitor's card is in dashboard mode |
| `pluginId`  | string  | e.g. `"anki"`; `""` for built-ins |

Bar items size themselves (`implicitWidth`, height = `Theme.pillHeight`) and
may set `visible: false` to drop out (separators adjust). Tiles are sized by
the grid (`anchors.fill` of their cell) and may hide; the grid watches each
tile's `visible` so `ifHidden` geometry applies live (e.g. a Bluetooth adapter
appearing), animated with `Theme.anim`.
Popups are opened via `PopupManager.toggle(popup)` with `DetailPopup`, exactly
as built-ins do today.

The optional plugin `root` component is instantiated once inside `ShellRoot`
(not per monitor) with `settings` and `pluginId`. It's where a plugin puts
floating windows (e.g. the Anki review window), `IpcHandler`s (for compositor
keybinds) and background processes.

If a plugin's component fails to load, the bar logs the error and shows
nothing in that slot (bar) or an empty cell (dashboard); the rest of the bar
keeps working.

### Built-ins

`ResourceMonitor` splits into `cpu` and `memory`. Built-in references:

| Name        | Bar item | Tile |
|-------------|----------|------|
| `clock`     | ✓ | ✓ (the big clock) |
| `cpu`       | ✓ | ✓ |
| `memory`    | ✓ | ✓ |
| `network`   | ✓ | ✓ |
| `bluetooth` | ✓ | ✓ |
| `volume`    | ✓ | ✓ |
| `battery`   | ✓ | ✓ |

Today's dashboard tiles are inline in `Dashboard.qml`; each becomes its own
file under the same contract. `WifiMenu` stays part of `network`.

### Runtime config loading

The HM module writes the final config (bar sections, dashboard grid, plugin
ids/files/settings) to a JSON file in the Nix store and the package wrapper is
re-wrapped with `CATPPUCCIN_BAR_CONFIG=<path>`. A `Config` singleton reads it
with `FileView`/`JsonAdapter` at startup.

- No env var (e.g. `nix run .`, or `qs -p .` in development): read
  `./dev-config.json` if present next to `shell.qml`, else built-in defaults
  identical to the Nix defaults. `dev-config.json` is gitignored; ship a
  `dev-config.example.json`. Editing it hot-reloads.
- Invalid JSON at runtime: log and fall back to defaults.

The defaults must exist in exactly one place that both Nix and QML read
(e.g. `defaults.json` in the repo, imported by the Nix module with
`lib.importJSON` and read by `Config` as the fallback).

### Layout rendering

- Top bar: three `RowLayout`s (left anchored left, center centered, right
  anchored right), each a `Repeater` over its references with automatic
  separators between visible items.
- Dashboard: a `Repeater` over tiles placing each `Loader` at
  `x = col * (cellW + gap)`, `y = row * (cellH + gap)`, size
  `w * cellW + (w - 1) * gap` × `h * cellH + (h - 1) * gap`, where
  `cellW = (width - (columns - 1) * gap) / columns` and likewise for height.
- `Bar.qml` replaces `Theme.expandSize` with the configured `width`/`height`
  for the card's expanded geometry; the overlay surface's fixed height must
  use the configured height. The morph mechanism is otherwise unchanged.
- `Theme.expandSize` and `Theme.tileGap` go away (superseded by config);
  everything else in `Theme` stays.

### What the Anki plugin will need (acceptance check for the API)

The API is good enough if project 2 can, without changing the bar:
- show a pill with a due count that opens a floating review window;
- show a tile with the next due card, flip/grade in place by clicking;
- share one service (due cards, sync state) between pill, tile and window via
  a singleton in its QML module;
- register an `IpcHandler` so the user can bind keys in Hyprland;
- run a Python helper (declared `runtimeInputs`);
- receive nested settings (lists of decks, per-deck field mappings).

### Testing

- `flake checks`:
  - Nix evaluation tests of the HM module: default config evaluates; each
    validation rule rejects a crafted bad config with the expected message
    (overlap, out of bounds, unknown ref, duplicate plugin id, bar-only item in
    dashboard, bad `ifHidden`).
  - An `examples/hello-plugin` built with `lib.mkPlugin` (one pill, one tile,
    a root with an `IpcHandler`) evaluates and builds.
  - `qmllint` over the bar's QML and the example plugin, with the module on
    the import path.
- Manual: with the battery/Bluetooth tiles forced hidden, check the defaults
  reflow like today.
- Manual: run with defaults and compare against today's bar and dashboard
  (screenshot in the request); run with `dev-config.json` using the example
  plugin in both bar and dashboard; check the morph is still smooth.

### Docs and migration

- README: new options, plugin authoring guide (`mkPlugin`, contract, stable
  API), and the dev-config workflow.
- The user's NixOS config needs no change to keep today's look. A proposed
  snippet for `home-modules/qsbar.nix` showing the new options goes in the
  README.
- Version bump to 0.2.0.

## Left to the builder

- Exact default grid numbers that best match today's dashboard.
- Whether built-in item files live in `modules/` or move into the
  `CatppuccinBar` module (internal either way).
- How the `Config` singleton is structured internally.
- Wording of validation errors.
- Which import-path environment variable Quickshell honours (verify early).
