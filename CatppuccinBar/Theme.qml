pragma Singleton

import Quickshell
import QtQuick

// Central design tokens for the whole bar.
// Palette: Catppuccin Mocha (https://catppuccin.com) by default, usually replaced
// by colours from the wallpaper; the colours and font come from the config (defaults.json, overridable as programs.catppuccinBar.theme).
// Tweak anything here and Quickshell hot-reloads it live.
Singleton {
    id: theme

    // --- Base / surfaces ---
    readonly property color crust:    Config.theme.colors.crust
    readonly property color mantle:   Config.theme.colors.mantle
    readonly property color base:     Config.theme.colors.base
    readonly property color surface0: Config.theme.colors.surface0
    readonly property color surface1: Config.theme.colors.surface1
    readonly property color surface2: Config.theme.colors.surface2
    readonly property color overlay0: Config.theme.colors.overlay0

    // --- Text ---
    readonly property color text:     Config.theme.colors.text
    readonly property color subtext1: Config.theme.colors.subtext1
    readonly property color subtext0: Config.theme.colors.subtext0

    // --- Accents ---
    readonly property color rosewater: Config.theme.colors.rosewater
    readonly property color flamingo:  Config.theme.colors.flamingo
    readonly property color pink:      Config.theme.colors.pink
    readonly property color mauve:     Config.theme.colors.mauve
    readonly property color red:       Config.theme.colors.red
    readonly property color maroon:    Config.theme.colors.maroon
    readonly property color peach:     Config.theme.colors.peach
    readonly property color yellow:    Config.theme.colors.yellow
    readonly property color green:     Config.theme.colors.green
    readonly property color teal:      Config.theme.colors.teal
    readonly property color sky:       Config.theme.colors.sky
    readonly property color sapphire:  Config.theme.colors.sapphire
    readonly property color blue:      Config.theme.colors.blue
    readonly property color lavender:  Config.theme.colors.lavender

    // --- Departure-board roles (every one is a palette slot, so the board
    //     follows the wallpaper) ---
    readonly property color board:     base       // the frame everything sits in
    readonly property color flap:      crust      // a flap cell's face (lower half)
    readonly property color flapTop:   Qt.tint(crust, Qt.rgba(text.r, text.g, text.b, 0.035))  // upper half, a step lighter
    readonly property color seam:      Qt.darker(crust, 1.8)  // the hinge line across a flap
    readonly property color letter:   text       // flap letters, normal readings
    readonly property color caption:  subtext0   // printed labels on the frame
    readonly property color rule:     surface0   // row and column rules
    readonly property color attention: yellow    // a row that needs you (lamp + letters)
    readonly property color alarm:    red        // a row that is failing
    readonly property color offInk:   surface2   // a row that is off, printed in place

    // The colour for a tone: "normal" | "attention" | "alarm" | "off".
    function toneColor(tone) {
        return tone === "attention" ? attention : tone === "alarm" ? alarm
             : tone === "off" ? offInk : letter;
    }
    // Plugins written before tones pass an accent; read the meaning back out.
    function toneFromAccent(c) {
        if (Qt.colorEqual(c, red) || Qt.colorEqual(c, maroon)) return "alarm";
        if (Qt.colorEqual(c, peach) || Qt.colorEqual(c, yellow)) return "attention";
        if (Qt.colorEqual(c, overlay0) || Qt.colorEqual(c, surface2)) return "off";
        return "normal";
    }

    // --- Bar geometry ---
    readonly property int   barHeight:   46
    readonly property int   barMargin:   6      // gap from top screen edge
    readonly property int   barMarginH:  30     // gap from left/right edges (matches Hyprland gaps)
    readonly property int   barRadius:   4
    readonly property int   pillHeight:  38
    readonly property int   pillRadius:  3
    readonly property int   gap:         6      // spacing between widgets
    readonly property int   sectionGap:  64     // least space between the clock and a side group
    readonly property real  barOpacity:  0.97

    // --- Flap cells: [width, height, letter size] per scale ---
    readonly property var   flapBar:   [17, 28, 21]
    readonly property var   flapRow:   [23, 34, 27]
    readonly property var   flapPopup: [28, 42, 34]
    readonly property var   flapBig:   [70, 104, 88]
    readonly property int   cellRadius: 2
    readonly property int   flipMs:     150   // one half of a flip; 0 turns flipping off

    // --- Dashboard board (size and grid come from Config.dashboard) ---
    readonly property int   tileRadius:   8
    readonly property int   tilePad:      18     // inner padding of a tile / row
    readonly property real  tileOpacity:  0.97
    readonly property int   clockBigSize: 70

    // --- Typography ---
    // Text: a condensed sans set in caps, like painted flap letters.
    // Icons: the Nerd Font's Material glyphs. Both ship with the flake.
    readonly property string font:          Config.theme.font
    readonly property string iconFont:      "Symbols Nerd Font"
    readonly property real  tracking:       1.6    // px letter spacing for printed captions
    readonly property int   fontSize:       18
    readonly property int   fontSizeSmall:  16
    readonly property int   fontSizeLarge:  21
    readonly property int   captionSize:    14
    readonly property int   iconSize:        22     // bar icons
    readonly property int   iconSizeChip:    22
    readonly property int   iconSizeSmall:   21
    readonly property int   iconSizeBattery: 21
    readonly property int   iconSizeLarge:   24     // popup header icons

    // --- Popups ---
    readonly property int   popupRadius:  8
    readonly property int   popupPad:     18
    readonly property real  popupOpacity: 1.0

    // --- Motion ---
    readonly property int   anim:      140  // ms for transitions
    readonly property int   morph:     360  // ms for the bar <-> board morph

    // --- Icons (Material Design glyphs from the Nerd Font) ---
    // Using codepoints keeps the source readable and unambiguous.
    readonly property var icons: ({
        clock:      String.fromCodePoint(0xf0954),  // clock
        cpu:        String.fromCodePoint(0xf0ee0),  // cpu-64-bit
        ram:        String.fromCodePoint(0xf035b),  // memory
        swap:       String.fromCodePoint(0xf04e1),  // swap-horizontal
        gauge:      String.fromCodePoint(0xf0182),  // gauge
        thermometer:String.fromCodePoint(0xf050f),  // thermometer
        wifi:       String.fromCodePoint(0xf05a9),  // wifi
        wifiOff:    String.fromCodePoint(0xf05aa),  // wifi-off
        ethernet:   String.fromCodePoint(0xf0200),  // ethernet
        bluetooth:      String.fromCodePoint(0xf00af),  // bluetooth
        bluetoothOn:    String.fromCodePoint(0xf00b1),  // bluetooth-connect (device connected)
        bluetoothOff:   String.fromCodePoint(0xf00b2),  // bluetooth-off
        headphones: String.fromCodePoint(0xf02cb),  // headphones
        speakerBt:  String.fromCodePoint(0xf04c3),  // speaker
        mouse:      String.fromCodePoint(0xf037d),  // mouse
        keyboard:   String.fromCodePoint(0xf030c),  // keyboard
        cellphone:  String.fromCodePoint(0xf011c),  // cellphone
        watch:      String.fromCodePoint(0xf0b5f),  // watch
        controller: String.fromCodePoint(0xf0b64),  // microsoft-xbox-controller
        ip:         String.fromCodePoint(0xf0a5f),  // ip-network
        router:     String.fromCodePoint(0xf11e0),  // router-network
        signal:     String.fromCodePoint(0xf091c),  // signal
        lock:       String.fromCodePoint(0xf033e),  // lock
        account:    String.fromCodePoint(0xf0004),  // account (username field)
        web:        String.fromCodePoint(0xf059f),  // web (captive-portal sign-in)
        check:      String.fromCodePoint(0xf012c),  // check
        chevron:    String.fromCodePoint(0xf0142),  // chevron-right (opens details)
        refresh:    String.fromCodePoint(0xf0450),  // refresh
        close:      String.fromCodePoint(0xf0156),  // close
        loading:    String.fromCodePoint(0xf0772),  // loading (spinner)
        volHigh:    String.fromCodePoint(0xf057e),  // volume-high
        volMed:     String.fromCodePoint(0xf0580),  // volume-medium
        volLow:     String.fromCodePoint(0xf057f),  // volume-low
        volOff:     String.fromCodePoint(0xf0581),  // volume-off (muted)
        speaker:    String.fromCodePoint(0xf04c3),  // speaker
        mic:        String.fromCodePoint(0xf036c),  // microphone
        micOff:     String.fromCodePoint(0xf036d),  // microphone-off (muted)
        flash:      String.fromCodePoint(0xf0241),  // flash (charging)
        heartPulse: String.fromCodePoint(0xf05f5),  // heart-pulse (health)
        clockFast:  String.fromCodePoint(0xf0fa4)   // clock-fast (time remaining)
    })

    // Dynamic icon helpers ------------------------------------------------
    function micIcon(muted) {
        return muted ? icons.micOff : icons.mic;
    }

    function volumeIcon(volume, muted) {
        if (muted || volume <= 0.001) return icons.volOff;
        if (volume < 0.34) return icons.volLow;
        if (volume < 0.67) return icons.volMed;
        return icons.volHigh;
    }

    function wifiStrengthIcon(signal) {
        if (signal >= 75) return String.fromCodePoint(0xf0928);  // wifi-strength-4
        if (signal >= 50) return String.fromCodePoint(0xf0925);  // wifi-strength-3
        if (signal >= 25) return String.fromCodePoint(0xf0922);  // wifi-strength-2
        if (signal > 0)   return String.fromCodePoint(0xf091f);  // wifi-strength-1
        return String.fromCodePoint(0xf092b);                    // wifi-strength-outline
    }

    // Map a freedesktop icon name (BlueZ device.icon) to a Nerd Font glyph.
    function bluetoothDeviceIcon(name) {
        const n = (name || "").toLowerCase();
        if (n.indexOf("headset") >= 0 || n.indexOf("headphone") >= 0) return icons.headphones;
        if (n.indexOf("audio") >= 0 || n.indexOf("speaker") >= 0)     return icons.speakerBt;
        if (n.indexOf("mouse") >= 0)                                   return icons.mouse;
        if (n.indexOf("keyboard") >= 0)                               return icons.keyboard;
        if (n.indexOf("phone") >= 0)                                  return icons.cellphone;
        if (n.indexOf("watch") >= 0)                                  return icons.watch;
        if (n.indexOf("gaming") >= 0 || n.indexOf("joypad") >= 0)     return icons.controller;
        return icons.bluetooth;
    }

    function batteryIcon(pct, charging) {
        if (charging) return String.fromCodePoint(0xf0084);   // battery-charging
        if (pct >= 95) return String.fromCodePoint(0xf0079);  // battery (full)
        const level = Math.round(pct / 10);
        if (level <= 0) return String.fromCodePoint(0xf008e); // battery-outline (empty)
        return String.fromCodePoint(0xf007a + (level - 1));   // battery-10 .. battery-90
    }

    // Load: normal, then attention from 85%, alarm from 95%.
    function loadTone(v) { return v >= 95 ? "alarm" : v >= 85 ? "attention" : "normal"; }
    function loadColor(v) { return toneColor(loadTone(v)); }
}
