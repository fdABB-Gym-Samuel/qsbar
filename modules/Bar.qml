import Quickshell
import QtQuick
import QtQuick.Layouts
import "../config"
import "../components"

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
    // Reserve exactly the bar's height. The compositor already accounts for the
    // top margin, so windows sit flush against the bar's bottom edge.
    exclusiveZone: Theme.barHeight

    // The window itself is transparent; the rounded card is drawn inside.
    color: "transparent"

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.barRadius
        color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, Theme.barOpacity)
        border.width: 1
        border.color: Theme.surface0

        // ----- Center: clock + date -----
        Clock {
            anchors.centerIn: parent
        }

        // ----- Right: system indicators (each opens a detail popup) -----
        RowLayout {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.gap

            ResourceMonitor {}
            Separator {}
            NetworkIndicator {}
            Separator { visible: bluetooth.visible }
            BluetoothIndicator { id: bluetooth }
            Separator {}
            AudioIndicator {}
            Separator { visible: battery.visible }
            BatteryIndicator { id: battery }
        }
    }
}
