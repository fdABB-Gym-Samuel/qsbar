# Product

<!-- impeccable:product-schema 1 -->

## Platform

desktop: a Quickshell (Qt 6 QML) layer-shell bar for Hyprland on Linux, shipped as a Nix flake. Not web; renders through Qt Quick on the compositor.

## Users

The owner of the machine: a single keyboard-driven Linux user on Hyprland who builds their own desktop. They glance at the bar dozens of times an hour while working in other windows, and see the dashboard whenever they switch to an empty workspace.

## Product Purpose

An always-present status strip (clock, CPU, memory, network, Bluetooth, volume, microphone, battery, plus plugin items) that turns into a centred dashboard of tiles when the current workspace is empty. Every item opens a detail popup with real controls (Wi-Fi connect, Bluetooth pairing, output/input device, mute, sliders). Success: information at a glance without reading, controls one click away, and nothing taking more screen than it earns.

## Positioning

One card that morphs between bar and dashboard (no separate widgets window), configured declaratively through Nix with build-time validation, and extended by plugins that contribute bar items, dashboard tiles and IPC roots (e.g. anki-bar, a flashcard reviewer).

## Operating Context

Used on both a laptop panel and an external desktop monitor equally. Lives over arbitrary wallpapers and tiled windows. Hot-reloads from `nix develop`; tested by headless sway screenshots.

## Capabilities and Constraints

- Must keep: the dashboard on an empty workspace; a plugin system so third-party items and tiles can live in the bar and the dashboard. The plugin API may change (breaking changes allowed) as long as plugins remain possible.
- Not binding: Catppuccin colours, the bar's top-edge position, the current shapes.
- Built-ins: clock, cpu, memory, network (with Wi-Fi management), bluetooth, volume, mic, battery; each is a bar item and a dashboard tile with a popup.
- Icons come from a Nerd Font (Material Design glyphs).

## Product Principles

- Glanceable first: state readable by colour and shape before text.
- Not busy: no ornament, glow or motion that doesn't report state.
- Not sparse: what the user glances for stays visible.
- Small: the bar takes the least screen it can; the dashboard only appears when nothing else is there.
- Extensible: plugins are first-class citizens of both surfaces.
