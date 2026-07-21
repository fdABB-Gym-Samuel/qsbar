pragma Singleton

import Quickshell
import QtQuick

// Central design tokens for the whole bar.
// Palette: Catppuccin Mocha (https://catppuccin.com).
// Tweak anything here and Quickshell hot-reloads it live.
Singleton {
    id: theme

    // --- Base / surfaces ---
    readonly property color crust:    "#11111b"
    readonly property color mantle:   "#181825"
    readonly property color base:     "#1e1e2e"
    readonly property color surface0: "#313244"
    readonly property color surface1: "#45475a"
    readonly property color surface2: "#585b70"
    readonly property color overlay0: "#6c7086"

    // --- Text ---
    readonly property color text:     "#cdd6f4"
    readonly property color subtext1: "#bac2de"
    readonly property color subtext0: "#a6adc8"

    // --- Accents ---
    readonly property color rosewater: "#f5e0dc"
    readonly property color flamingo:  "#f2cdcd"
    readonly property color pink:      "#f5c2e7"
    readonly property color mauve:     "#cba6f7"
    readonly property color red:       "#f38ba8"
    readonly property color maroon:    "#eba0ac"
    readonly property color peach:     "#fab387"
    readonly property color yellow:    "#f9e2af"
    readonly property color green:     "#a6e3a1"
    readonly property color teal:      "#94e2d5"
    readonly property color sky:       "#89dceb"
    readonly property color sapphire:  "#74c7ec"
    readonly property color blue:      "#89b4fa"
    readonly property color lavender:  "#b4befe"

    // --- Bar geometry ---
    readonly property int   barHeight:   34
    readonly property int   barMargin:   6      // gap from screen edges (floating look)
    readonly property int   barRadius:   14
    readonly property int   pillHeight:  24
    readonly property int   pillRadius:  12
    readonly property int   gap:         6      // spacing between widgets
    readonly property real  barOpacity:  0.92   // translucency of the bar background

    // --- Typography ---
    // Needs a Nerd Font for the glyphs. The flake installs JetBrainsMono Nerd Font.
    readonly property string font:     "JetBrainsMono Nerd Font"
    readonly property int   fontSize:  13
    readonly property int   iconSize:  14

    // --- Motion ---
    readonly property int   anim:      140  // ms for transitions
}
