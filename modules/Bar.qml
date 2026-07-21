import Quickshell
import QtQuick
import QtQuick.Layouts
import "../config"

// A single floating top bar for one monitor.
PanelWindow {
    id: bar

    // Floating look: anchor to three edges and inset with margins.
    anchors {
        top: true
        left: true
        right: true
    }
    margins {
        top: Theme.barMargin
        left: Theme.barMargin
        right: Theme.barMargin
    }

    implicitHeight: Theme.barHeight
    // Reserve the bar's height + top gap so windows don't draw underneath.
    exclusiveZone: Theme.barHeight + Theme.barMargin

    // The window itself is transparent; the rounded card is drawn inside.
    color: "transparent"

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.barRadius
        color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, Theme.barOpacity)
        border.width: 1
        border.color: Theme.surface0

        // ----- Left: workspaces -----
        Workspaces {
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
        }

        // ----- Center: clock + date -----
        Clock {
            anchors.centerIn: parent
        }

        // ----- Right: system indicators -----
        RowLayout {
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.gap

            ResourceMonitor {}
            NetworkIndicator {}
            AudioIndicator {}
            BatteryIndicator {}
        }
    }
}
