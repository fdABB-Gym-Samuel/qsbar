# Catppuccin Quickshell bar

A floating top bar for [Quickshell](https://quickshell.outfoxxed.me) drawn like a
station **departure board**: every reading sits in split-flap cells that flip when
it changes, and the only colour that speaks is a state (amber for something that
needs you, red for something failing). The colours come from the theme palette,
Catppuccin Mocha unless you pass your own (e.g. from your wallpaper). Ships as a Nix
flake: hack on it live with `nix develop`, or import the module into your
system/home-manager flake.

![layout](https://img.shields.io/badge/layout-clock%20%C2%B7%20cpu%20ram%20net%20vol%20bat-cba6f7)

## What's on the bar

| Section | Widget |
|---------|--------|
| Center  | Clock (flaps) + date |
| Right   | CPU %, RAM %, network, Bluetooth, volume, battery |

On an empty workspace the bar folds into **the dashboard**: framed panels docked
at the left edge, vertically centred, by default, holding a big flap clock, quick settings (Wi-Fi,
Bluetooth, mic and speaker toggles plus the volume slider), system rows (lamp, name,
reading, meter) and a calendar. Where it sits, its size and which tiles share a
panel are all configurable. Every bar cell, row and toggle is clickable and opens its own **detail popup**
(opening one closes any other):

- **CPU** → usage, core count, load average, uptime
- **Memory** → RAM used/free, swap
- **Network** → interface, SSID, signal, IP, gateway, **plus Wi-Fi management**:
  toggle the radio, scan/list nearby networks, and click to connect (with a
  password prompt for secured networks) — via `nmcli`
- **Volume** → output device, a draggable volume slider, and a mute toggle
  (scroll the cell directly to change volume)
- **Microphone** → the same for the default input (a board row by default; add
  `"mic"` to the bar to get a cell too). A muted mic is amber.
- **Battery** → charge state, time remaining, charge/discharge rate, health

In the bar, battery and Bluetooth drop out on machines without them; on the board
their rows stay, printed grey ("NO BATTERY", "NO ADAPTER"). Text is set in Barlow
Condensed, icons are Material Design glyphs from Symbols Nerd Font.

## Try it right now

From this directory (no install, nothing touched permanently):

```sh
nix run .
```

…or straight from a git remote once you've pushed it:

```sh
nix run github:<you>/quickshell-bar
```

## Develop / customise live

```sh
nix develop        # quickshell, the Nerd Font, qmllint and the test tools
qs -p .            # launch the bar; edits hot-reload instantly
```

All colours, sizes, fonts, animation timings and the icon set live in
[`CatppuccinBar/Theme.qml`](CatppuccinBar/Theme.qml) — change a value and the bar
reloads live. Each built-in widget is a bar item and a dashboard tile in
[`builtins/`](builtins).

To try a layout without rebuilding, copy `dev-config.example.json` to
`dev-config.json` (gitignored) and edit it; keys you leave out come from
`defaults.json`. `CATPPUCCIN_BAR_FORCE=dashboard qs -p .` (or `=bar`) pins the
mode, so you can look at the dashboard with windows open.

Tests:

```sh
nix flake check                         # Nix validation, layout math, home-manager module, QML imports
scripts/regress.sh <git-ref> dashboard /tmp/out   # screenshot diff vs. a commit (headless sway)
tests/smoke-cases.sh <git-ref> /tmp/out           # broken plugin / bad config / example plugin
```

## Configure the layout

Everything is optional; the defaults are the bar shown above.

```nix
programs.catppuccinBar = {
  enable = true;

  # Top bar: built-ins are clock cpu memory network bluetooth volume mic battery.
  bar = {
    left   = [ ];
    center = [ "clock" ];
    right  = [ "cpu" "memory" "network" "bluetooth" "volume" "battery" ];
  };

  # Dashboard (shown when the workspace is empty): tiles on a grid, each in a
  # framed panel. Tiles with the same `panel` name share one frame and touch;
  # `gap` is the space between panels.
  dashboard = {
    width = 440; height = 740;   # pixels
    columns = 12; rows = 18;     # cell size follows from these
    gap = 14;
    position = { horizontal = "left"; vertical = "center"; };   # left|center|right, top|center|bottom
    margin = 16;                 # from the screen edges it is pinned to
    tiles = [
      { id = "clock";    col = 0; row = 0;  w = 12; h = 4; }
      { id = "controls"; col = 0; row = 4;  w = 12; h = 5; }
      { id = "cpu";      col = 0; row = 9;  w = 12; h = 1; panel = "system"; }
      { id = "memory";   col = 0; row = 10; w = 12; h = 1; panel = "system"; }
      { id = "battery";  col = 0; row = 11; w = 12; h = 1; panel = "system"; }
      { id = "calendar"; col = 0; row = 12; w = 12; h = 6; }
    ];
  };
};
```

For a centred control centre instead, set `position = { horizontal = "center";
vertical = "center"; }`, a wider `width`, and lay tiles out side by side. Rows (cpu,
memory, network, volume, mic, battery, bluetooth) show their meter from 380 px wide
and an icon and status word from 540 px; narrower than 300 px they stack. A tile
that hides itself leaves its cells empty unless another tile claims them with
`ifHidden`.
Overlapping tiles, tiles off the grid, unknown names and the like fail at
`nixos-rebuild` / `home-manager switch` with a message naming the entry.

## Plugins

A plugin is a Nix package that adds bar items, dashboard tiles and/or a
once-per-shell root object. Add it with its settings, then place its items
like built-ins — `"<id>"` for its default item, `"<id>/<name>"` for others:

```nix
programs.catppuccinBar = {
  plugins = [
    { package = inputs.some-plugin.packages.${pkgs.system}.default;
      settings = { greeting = "Hej"; }; }
  ];
  bar.right = [ "cpu" "memory" "network" "volume" "hello" ];
};
```

### Writing a plugin

A plugin is a directory that is a QML module (it has a `qmldir`), built with
`lib.mkPlugin`. See [`examples/hello-plugin`](examples/hello-plugin) and its
`hello-plugin` package in `flake.nix`.

```nix
packages.${system}.default = catppuccin-bar.lib.mkPlugin pkgs {
  pname = "my-plugin";
  src = ./.;                       # contains qmldir + the files below
  id = "mine";                     # lowercase letters, digits, "-"
  qmlModule = "MyPlugin";          # the `module` line of your qmldir
  barItems.default = "MyPill.qml"; # bar items, by name
  tiles.default = "MyTile.qml";    # dashboard tiles, by name
  root = "MyRoot.qml";             # optional: created once per shell
  runtimeInputs = [ pkgs.jq ];     # optional: programs your QML runs
  qtModules = [ "qtmultimedia" ];  # optional: Qt modules your QML imports that Quickshell
                                   # lacks, by name: taken from the bar's own nixpkgs, so the Qt
                                   # matches Quickshell's (QML modules + Qt plugins go on its paths)
};
```

**Contract.** The bar gives bar items and tiles these properties if they
declare them. `settings` and `pluginId` are set when the component is created
(already there in `Component.onCompleted`; they may be `required`); `screen`
and `expanded` are bound right after, so declare those as plain properties:

| Property    | Type   | Meaning |
|-------------|--------|---------|
| `settings`  | var    | Your `settings` from home-manager |
| `pluginId`  | string | Your plugin id |
| `screen`    | var    | The monitor this instance is on (bar items and tiles) |
| `expanded`  | bool   | Whether that monitor shows the dashboard (bar items and tiles) |

The root object gets `settings` and `pluginId`. It is the place for floating
windows, `IpcHandler`s (bind them to keys in your compositor with
`qs ipc call <target> <function>`) and background processes.

- Bar items size themselves (`implicitWidth`; height `Theme.pillHeight`) and
  may set `visible: false` to drop out — separators adjust.
- Tiles are sized by the grid and may hide themselves too.
- Tiles get mouse input only (the dashboard never takes keyboard focus). For
  keyboard interaction, open your own window from the root.
- Put shared state in a `singleton` of your module: every pill and tile, on
  every monitor, sees the same instance.
- If your component fails to load, the bar logs it and leaves the slot empty.

**Stable API** (`import CatppuccinBar`): `Theme`, `PopupManager`, `Config`
and the components `Tile`, `StatTile`, `Pill`, `DetailPopup`, `PopupRow`,
`Meter`, `Spinner`, `Separator`, `FlapText`, `Flap`, `Lamp`, `Caption`,
`BoardButton`, `BoardSwitch`, `BoardSlider`.

To fit the board, say what state a reading is in rather than picking a colour:
`Pill` and `StatTile` take `tone` (`"normal"`, `"attention"`, `"alarm"` or
`"off"`); `Pill` also takes `caption` (a printed label before the flaps) and
`cells` (pad the reading so it doesn't jump), `StatTile` takes `status` (the
right-hand word) and `cells`. Older plugins that set `accent` still work: red
reads as alarm, peach/yellow as attention, overlay0 as off, anything else as
normal. `Theme.toneColor(tone)` gives the colour for your own drawing. The services (`SysInfo`, `NetInfo`,
`AudioService`, `BluetoothService`, `HyprSpecial`) are importable but
internal and may change.

## Install on a system

### Home Manager (recommended)

`flake.nix`:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    quickshell-bar.url = "git+ssh://git@github.com/fdABB-Gym-Samuel/qsbar";  # or "path:/home/you/src/qsbar"
  };
}
```

In your home-manager configuration:

```nix
{ inputs, ... }:
{
  imports = [ inputs.quickshell-bar.homeManagerModules.default ];

  programs.catppuccinBar = {
    enable = true;
    installFonts = true;   # installs Barlow Condensed + Symbols Nerd Font (default: true)
    systemd.enable = true; # optional: run as a graphical-session user service
  };
}
```

If you'd rather launch it from Hyprland instead of the systemd service, leave
`systemd.enable = false` and add to `hyprland.conf`:

```
exec-once = catppuccin-bar
```

### NixOS (system-wide package + font)

```nix
{ inputs, ... }:
{
  imports = [ inputs.quickshell-bar.nixosModules.default ];
  programs.catppuccinBar.enable = true;   # installs the `catppuccin-bar` command + font
}
```

Then start it from your compositor (`exec-once = catppuccin-bar`).

## Configuration reference

Everything you can configure, in one place. With home-manager it's all under
`programs.catppuccinBar`. Without Nix, the same layout goes in a JSON file (see below).

### Home Manager options

| Option | Type | Default | What it does |
|---|---|---|---|
| `enable` | bool | `false` | Install the bar (`catppuccin-bar` on your `PATH`). |
| `package` | package | this flake's | The bar before your layout and plugins are applied. |
| `finalPackage` | package, read-only | – | `package` wrapped with your layout and plugins; this is what gets installed. Use it e.g. in your own systemd unit. |
| `installFonts` | bool | `true` | Install Barlow Condensed and Symbols Nerd Font and enable fontconfig. |
| `systemd.enable` | bool | `false` | Run the bar as a user service tied to `graphical-session.target`. Otherwise start it yourself (`exec-once = catppuccin-bar`). |
| `bar.left` | list of names | `[ ]` | Items on the left of the top bar, in order. |
| `bar.center` | list of names | `[ "clock" ]` | Items in the middle, in order. |
| `bar.right` | list of names | `[ "cpu" "memory" "network" "bluetooth" "volume" "battery" ]` | Items on the right, in order. |
| `dashboard.width` | int (px) | `440` | Width of the dashboard shown on an empty workspace. |
| `dashboard.height` | int (px) | `740` | Its height. |
| `dashboard.columns` | int | `12` | Grid columns. |
| `dashboard.rows` | int | `18` | Grid rows. Cell size follows from width/height and columns/rows. |
| `dashboard.gap` | int (px) | `14` | Space between panels (tiles sharing a panel touch). |
| `dashboard.position.horizontal` | `"left"`, `"center"`, `"right"` | `"left"` | Where the dashboard sits across the screen. |
| `dashboard.position.vertical` | `"top"`, `"center"`, `"bottom"` | `"center"` | Where it sits down the screen. |
| `dashboard.margin` | int (px) | `16` | Distance from the screen edges it is pinned to. |
| `dashboard.tiles` | list of tiles | today's layout (see `defaults.json`) | The tiles and where they sit; replaces the default list entirely. |
| `plugins` | list of `{ package; settings; }` | `[ ]` | Plugins, each with its own settings (passed to the plugin as JSON). |
| `theme.colors` | attrs of `"#rrggbb"` / `"#rrggbbaa"` | `{ }` (Catppuccin Mocha) | Override palette colours by name, e.g. `{ base = "#1e1e2e"; mauve = "#cba6f7"; }`. Names: `crust mantle base surface0 surface1 surface2 overlay0 text subtext0 subtext1 rosewater flamingo pink mauve red maroon peach yellow green teal sky sapphire blue lavender`. |
| `theme.font` | string or null | `null` (Barlow Condensed) | Font family for text. Icons always use Symbols Nerd Font. |

**A tile** is `{ id; col; row; w; h; panel ? null; ifHidden ? null; }`:
- `col`/`row`: 0-based position of its top-left cell; `w`/`h`: size in cells.
- `panel`: tiles with the same name share one frame (its box is their bounding box,
  and no other tile may sit inside it); ruled lines separate them. Without one, a
  tile gets its own frame.
- `ifHidden = { tile; col ? ; row ? ; w ? ; h ? ; }`: while the tile named `tile` is hidden
  (e.g. no battery), use this geometry instead; fields you leave out keep the tile's own.
  It may only grow into the hidden tile's cells.

**Names** in `bar.*` and tile `id`s:
- built-ins: `clock cpu memory network bluetooth volume mic battery` (each is both a bar item
  and a tile), and the tile-only `calendar` (scroll to page months, click for today) and
  `controls` (quick settings);
- `"<plugin id>"` for a plugin's default item or tile;
- `"<plugin id>/<name>"` for its other ones.
`battery` hides itself without a battery, `bluetooth` without an adapter.

**Checked at build time:** overlapping tiles, tiles off the grid, zero sizes, unknown names,
names used twice, items placed where they have no form (e.g. a bar-only plugin item as a
tile), bad `ifHidden`, a tile inside a panel it isn't part of, and duplicate or invalid plugin ids. Each fails `home-manager switch`
/ `nixos-rebuild` with a message naming the entry.

### NixOS module

`programs.catppuccinBar.enable` only installs the `catppuccin-bar` command and the font
system-wide, with the default layout. For layout and plugins use the home-manager module.

### Without Nix: the JSON config

The bar reads its layout from, in order:
1. the file named by `CATPPUCCIN_BAR_CONFIG`;
2. `dev-config.json` next to `shell.qml`, which is watched, so edits apply live;
3. otherwise `defaults.json` alone.

The keys are the same as the Nix options (`bar`, `dashboard`, `plugins`), and anything you
leave out comes from `defaults.json`. Copy `dev-config.example.json` to start. Arrays replace
the default arrays, so a `dashboard.tiles` list must list every tile. Plugins are given by
absolute file paths:

```json
{
  "bar": { "right": ["cpu", "memory", "network", "volume", "battery", "hello"] },
  "dashboard": { "width": 500, "height": 300, "columns": 4, "rows": 2,
                 "tiles": [ { "id": "clock", "col": 0, "row": 0, "w": 4, "h": 1 },
                            { "id": "hello", "col": 0, "row": 1, "w": 2, "h": 1 } ] },
  "plugins": [{
    "id": "hello",
    "barItems": { "default": "/path/to/hello-plugin/HelloPill.qml" },
    "tiles":    { "default": "/path/to/hello-plugin/HelloTile.qml" },
    "root": "/path/to/hello-plugin/HelloRoot.qml",
    "settings": { "greeting": "Hej" }
  }]
}
```

Nothing checks this file the way Nix does. A value of the wrong type is ignored, with a
warning, and the default is used. An unknown name or a plugin file that fails to load is
skipped, with an error logged. A broken file falls back to the defaults. Run the bar with its
QML module on the import path: `QML_IMPORT_PATH=/path/to/qsbar qs -p /path/to/qsbar`.

### Environment variables

| Variable | Effect |
|---|---|
| `CATPPUCCIN_BAR_CONFIG` | The JSON config file (the home-manager module sets this in `finalPackage`). It is watched; edits apply live. |
| `CATPPUCCIN_BAR_FORCE` | `bar` or `dashboard`: pin the mode, e.g. to look at the dashboard with windows open. |
| `QML_IMPORT_PATH` | Must include this repo's root (or the package's `lib/qt-6/qml`) so `import CatppuccinBar` works; plugins' module folders are added the same way. |
| `FONTCONFIG_FILE` | The packaged binary sets a default that includes its fonts; set your own to override. |
| `CATPPUCCIN_BAR_POPUP` | Development: open the popup with this title (e.g. `volume`) at start, for screenshots. |

### Theme and live reload

**Colours and the font** are options (`theme.colors`, `theme.font`; in JSON, `"theme": {
"colors": { … }, "font": "…" }`). Plugins use the same `Theme`, so they follow
automatically. Sizes, timings and icons stay in
[`CatppuccinBar/Theme.qml`](CatppuccinBar/Theme.qml).

**Changes apply to the running bar, with no restart:**
- Home Manager writes the config to `~/.config/catppuccin-bar/config.json`, which the bar
  watches.
- After every switch it also runs `catppuccin-bar ipc call bar reload`, in case the watch
  missed the file being replaced.
- Run that command yourself after editing a JSON config by hand. Layout and plugin changes
  apply the same way.

## Requirements & dependencies

- **Compositor:** a `wlr-layer-shell` Wayland compositor (Hyprland, Sway, river, …).
  The **dashboard needs Hyprland**: it opens when Hyprland reports an empty workspace (and
  closes for a shown scratchpad). On other compositors the bar stays a top bar.
- **Fonts:** *Barlow Condensed* for text and *Symbols Nerd Font* for icons; the flake
  bundles both and the modules install them. `theme.font` changes the text face.
- **Runtime tools** (bundled into the packaged binary's `PATH`): `ip` (iproute2) for
  the network status, `iwgetid` (wireless-tools, optional) for the Wi-Fi SSID,
  `nmcli` (NetworkManager) for Wi-Fi management, and coreutils. Network *status*
  works without NetworkManager; the Wi-Fi *management* controls require it (they
  show as unavailable otherwise).
- **Audio:** PipeWire (via Quickshell's PipeWire service).
- **Battery:** UPower.

## Layout of this repo

```
shell.qml              entry point: one Bar per monitor, plus plugin roots
defaults.json          default layout (read by Nix and QML)
builtins.json          built-in item/tile names -> files
builtins/              built-in bar items (*Item.qml) and dashboard tiles (*Tile.qml)
CatppuccinBar/         the `CatppuccinBar` QML module: Theme, Config, services,
                       shared components (Pill, Tile, StatTile, DetailPopup, …)
                       and layout.mjs (pure layout math)
modules/Bar.qml        the floating panel that morphs into the dashboard
modules/BarSection.qml one section of the top bar (items + separators)
modules/DashboardGrid.qml  the dashboard grid
modules/SlotLoader.qml loads an item/tile by name and applies the contract
nix/lib.nix            validation and runtime-config generation
nix/hm-module.nix      the home-manager module
examples/hello-plugin  example plugin
scripts/, tests/       headless screenshot tests and unit tests
flake.nix              dev shell, packages, lib, modules, checks
```
