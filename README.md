# Catppuccin Quickshell bar

A good-looking floating top bar for [Quickshell](https://quickshell.outfoxxed.me),
themed with **Catppuccin Mocha**. Ships as a Nix flake: hack on it live with
`nix develop`, or import the module into your system/home-manager flake.

![layout](https://img.shields.io/badge/layout-clock%20%C2%B7%20cpu%20ram%20net%20vol%20bat-cba6f7)

## What's on the bar

| Section | Widget |
|---------|--------|
| Center  | Clock + date |
| Right   | CPU %, RAM %, network, volume, battery |

Every system widget on the right is clickable and opens its own **detail popup**
(opening one closes any other):

- **CPU** → usage, core count, load average, uptime, top processes by CPU
- **Memory** → RAM used/free, swap, top processes by memory
- **Network** → interface, SSID, signal, IP, gateway, **plus Wi-Fi management**:
  toggle the radio, scan/list nearby networks, and click to connect (with a
  password prompt for secured networks) — via `nmcli`
- **Volume** → output device, a draggable volume slider, and a mute toggle
  (scroll the pill directly to change volume)
- **Battery** → charge state, time remaining, charge/discharge rate, health

The battery pill hides itself automatically on machines without a battery.
Material Design glyphs are used throughout so every icon is crisp and unambiguous.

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
nix develop        # drops you in a shell with quickshell + the Nerd Font + qmllint
qs -p .            # launch the bar; edits hot-reload instantly
```

All colours, sizes, fonts, animation timings and the icon set live in
[`config/Theme.qml`](config/Theme.qml) — change a value and the bar reloads live.
Each widget is its own file in [`modules/`](modules); remove one from the row in
[`modules/Bar.qml`](modules/Bar.qml) to drop it.

Lint after edits:

```sh
qmllint -I "$(nix eval --raw nixpkgs#quickshell)/lib/qt-6/qml" -I . shell.qml modules/*.qml
```

## Install on a system

### Home Manager (recommended)

`flake.nix`:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager";
    quickshell-bar.url = "github:<you>/quickshell-bar";  # or "path:/home/you/.config/quickshell"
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
    installFonts = true;   # installs JetBrainsMono Nerd Font (default: true)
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

## Requirements & dependencies

- **Compositor:** any `wlr-layer-shell` Wayland compositor (Hyprland, Sway, river, …).
  The bar is compositor-agnostic — nothing is Hyprland-specific.
- **Font:** a Nerd Font for the glyphs. The flake installs *JetBrainsMono Nerd Font*;
  if you use your own, set `Theme.font` in `config/Theme.qml`.
- **Runtime tools** (bundled into the packaged binary's `PATH`): `ip` (iproute2) for
  the network status, `iwgetid` (wireless-tools, optional) for the Wi-Fi SSID,
  `ps` (procps) for the top-process list, `nmcli` (NetworkManager) for Wi-Fi
  management, and coreutils. Network *status* works without NetworkManager; the
  Wi-Fi *management* controls require it (they show as unavailable otherwise).
- **Audio:** PipeWire (via Quickshell's PipeWire service).
- **Battery:** UPower.

## Layout of this repo

```
shell.qml              entry point — one Bar per monitor
config/Theme.qml       Catppuccin Mocha palette, sizing/typography tokens, icon set
components/Pill.qml    reusable rounded icon+label chip (emits clicked/wheel)
components/DetailPopup.qml   styled popup card anchored under a widget
components/Meter.qml   slim progress bar used in popups
components/PopupRow.qml label/value row used in popups
modules/Bar.qml        the floating panel; arranges the sections
modules/Clock.qml      clock + date
modules/ResourceMonitor.qml  CPU + RAM pills + system popup (/proc, ps)
modules/NetworkIndicator.qml network status + details popup (default route)
modules/AudioIndicator.qml   PipeWire sink volume + controls popup
modules/BatteryIndicator.qml UPower battery + details popup
flake.nix              dev shell, package, HM module, NixOS module
```
