import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import CatppuccinBar
import "../CatppuccinBar/layout.mjs" as Layout

// One scope per monitor holding two layer surfaces:
//   1. a static, invisible "reserver" that always holds the bar's strip, and
//   2. a fixed-size overlay whose inner "card" morphs between a floating top bar
//      (workspace has windows) and the dashboard (workspace empty), placed by
//      Config.dashboard.position and margin.
//
// Crucially, NOTHING animates the layer surfaces themselves. Animating a layer
// surface's size/position needs a compositor configure round-trip every frame, so
// the real geometry lags the animation and the content jitters. Instead the
// overlay is a fixed size and only the inner Item animates — pure QML/GPU, smooth.
Scope {
    id: bar

    property var screen: null
    // Expanded dashboard size, from the configured grid.
    readonly property int dashW: Config.dashboard.width
    readonly property int dashH: Config.dashboard.height
    // Where the dashboard sits (Config.dashboard.position and margin).
    readonly property var dashAt: bar.screen ? Layout.dashboardOrigin(Config.dashboard, bar.screen.width, bar.screen.height) : ({ x: 0, y: 0 })

    // --- Is this monitor's active workspace empty? ---
    readonly property var hlMonitor: Hyprland.monitorFor(bar.screen)
    readonly property var activeWs: hlMonitor ? hlMonitor.activeWorkspace : null
    readonly property int windowCount: (activeWs && activeWs.toplevels) ? activeWs.toplevels.values.length : 0
    // A shown scratchpad (special workspace) overlays the normal one with real,
    // visible windows, so the dashboard must collapse to the bar for it too —
    // even when the underlying workspace is empty. HyprSpecial tracks visibility
    // live (Quickshell 0.3.0 doesn't parse the special-workspace events itself).
    readonly property bool specialShown: hlMonitor ? HyprSpecial.shownFor(hlMonitor.name) !== "" : false
    // Expand only when we can actually see the workspace is empty. Without the
    // Hyprland integration (activeWs null) we degrade to the normal bar.
    // CATPPUCCIN_BAR_FORCE=bar|dashboard pins the mode (tests / development).
    readonly property string force: Quickshell.env("CATPPUCCIN_BAR_FORCE") ?? ""
    readonly property bool expanded: force === "dashboard" ? true
        : force === "bar" ? false
        : activeWs !== null && windowCount === 0 && !specialShown

    // ----- Static reserver: never moves, so it never jostles other windows -----
    PanelWindow {
        screen: bar.screen
        anchors { top: true; left: true; right: true }
        margins { top: Theme.barMargin; left: Theme.barMarginH; right: Theme.barMarginH }
        implicitHeight: Theme.barHeight
        exclusiveZone: Theme.barHeight
        color: "transparent"
        mask: Region {}   // input-transparent: it only reserves space, never eats clicks
    }

    // ----- Fixed overlay: spans the top of the screen down past the dashboard's
    //       bottom edge, so the card can morph anywhere in that region without the
    //       surface ever resizing. Input is confined to the card by the mask. -----
    PanelWindow {
        id: win
        screen: bar.screen
        anchors { top: true; left: true; right: true }
        implicitHeight: Math.max(bar.dashAt.y + bar.dashH, Theme.barMargin + Theme.barHeight) + Theme.barMargin
        exclusionMode: ExclusionMode.Ignore   // reserve nothing; sit above the reserver's strip
        color: "transparent"
        mask: Region { item: card }           // only the visible card is interactive

        // The morphing card. Its geometry animates as plain QML values, so every
        // child anchored to it follows smoothly with no surface round-trips.
        Item {
            id: card
            clip: true
            x:      bar.expanded ? bar.dashAt.x : Theme.barMarginH
            y:      bar.expanded ? bar.dashAt.y : Theme.barMargin
            width:  bar.expanded ? bar.dashW : (bar.screen.width - 2 * Theme.barMarginH)
            height: bar.expanded ? bar.dashH : Theme.barHeight

            Behavior on x      { NumberAnimation { duration: Theme.morph; easing.type: Easing.InOutQuart } }
            Behavior on y      { NumberAnimation { duration: Theme.morph; easing.type: Easing.InOutQuart } }
            Behavior on width  { NumberAnimation { duration: Theme.morph; easing.type: Easing.InOutQuart } }
            Behavior on height { NumberAnimation { duration: Theme.morph; easing.type: Easing.InOutQuart } }

            // ----- Bar-mode background card (fades out as the dashboard takes over) -----
            Rectangle {
                anchors.fill: parent
                radius: Theme.barRadius
                color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, Theme.barOpacity)
                border.width: 1
                border.color: Theme.surface0
                opacity: bar.expanded ? 0 : 1
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.morph } }
            }

            // ----- Bar-mode content -----
            // Fixed at the bar's size and centered, so it never reflows while the
            // card morphs; the card clips it when the card is smaller.
            Item {
                id: barLayer
                width: bar.screen.width - 2 * Theme.barMarginH
                height: Theme.barHeight
                anchors.centerIn: parent
                opacity: bar.expanded ? 0 : 1
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.anim } }

                BarSection {
                    id: leftSection
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    refs: Config.bar.left
                    screen: bar.screen
                    expanded: bar.expanded
                }

                // Centred, unless a side group has grown close: then it moves
                // away just enough to keep Theme.sectionGap clear.
                BarSection {
                    anchors.verticalCenter: parent.verticalCenter
                    x: {
                        const centred = (parent.width - width) / 2;
                        const maxX = rightSection.x - Theme.sectionGap - width;
                        const minX = leftSection.x + leftSection.width + Theme.sectionGap;
                        return Math.round(Math.max(minX, Math.min(centred, maxX)));
                    }
                    Behavior on x { NumberAnimation { duration: Theme.anim } }
                    refs: Config.bar.center
                    screen: bar.screen
                    expanded: bar.expanded
                }

                BarSection {
                    id: rightSection
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    refs: Config.bar.right
                    screen: bar.screen
                    expanded: bar.expanded
                }
            }

            // ----- Expanded dashboard -----
            // Fixed at the configured size and centered; clipped by the card while
            // the card is smaller than the dashboard.
            DashboardGrid {
                screen: bar.screen
                expanded: bar.expanded
                anchors.centerIn: parent
                opacity: bar.expanded ? 1 : 0
                visible: opacity > 0
                Behavior on opacity { NumberAnimation { duration: Theme.morph } }
            }
        }
    }
}
