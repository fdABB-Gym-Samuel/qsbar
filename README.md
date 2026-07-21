# Catppuccin Quickshell bar

A good-looking floating top bar for [Quickshell](https://quickshell.outfoxxed.me) on
**Hyprland**, themed with **Catppuccin Mocha**. Ships as a Nix flake: hack on it live
with `nix develop`, or import the module into your system/home-manager flake.

![layout](https://img.shields.io/badge/layout-workspaces%20%C2%B7%20clock%20%C2%B7%20cpu%20ram%20net%20vol%20bat-cba6f7)

## What's on the bar

| Section | Widget |
|---------|--------|
| Left    | Hyprland workspace pills (click to switch, active one glows mauve) |
| Center  | Clock + date |
| Right   | CPU %, RAM %, network, volume (scroll to change / click to mute), battery |

The battery pill hides itself automatically on machines without a battery.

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

All colours, sizes, fonts and animation timings live in
[`config/Theme.qml`](config/Theme.qml) — change a value and the bar reloads live.
Each widget is its own file in [`modules/`](modules); remove one from the row in
[`modules/Bar.qml`](modules/Bar.qml) to drop it (e.g. delete the `Workspaces {}` line
if you don't want workspaces).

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

- **Compositor:** Hyprland (workspace widget uses Hyprland IPC; everything else is
  compositor-agnostic).
- **Font:** a Nerd Font for the glyphs. The flake installs *JetBrainsMono Nerd Font*;
  if you use your own, set `Theme.font` in `config/Theme.qml`.
- **Runtime tools** (bundled into the packaged binary's `PATH`): `ip` (iproute2) for
  the network widget, `iwgetid` (wireless-tools, optional) for the Wi-Fi SSID,
  and coreutils. No NetworkManager required.
- **Audio:** PipeWire (via Quickshell's PipeWire service).
- **Battery:** UPower.

## Layout of this repo

```
shell.qml              entry point — one Bar per monitor
config/Theme.qml       Catppuccin Mocha palette + all sizing/typography tokens
components/Pill.qml    reusable rounded icon+label chip
modules/Bar.qml        the floating panel; arranges the three sections
modules/Workspaces.qml Hyprland workspace pills
modules/Clock.qml      clock + date
modules/ResourceMonitor.qml  CPU + RAM from /proc
modules/NetworkIndicator.qml network status from the default route
modules/AudioIndicator.qml   PipeWire sink volume
modules/BatteryIndicator.qml UPower battery
flake.nix              dev shell, package, HM module, NixOS module
```
