import Quickshell
import QtQuick
import CatppuccinBar

// The time in flap cells, the date printed beside it. Ticks on the minute.
Row {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""
    spacing: 8

    SystemClock { id: clock; precision: SystemClock.Minutes }

    Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        FlapText { text: Qt.formatDateTime(clock.date, "HH"); dims: Theme.flapBar }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: ":"
            color: Theme.caption
            font.family: Theme.font
            font.weight: Font.DemiBold
            font.pixelSize: 16
        }
        FlapText { text: Qt.formatDateTime(clock.date, "mm"); dims: Theme.flapBar }
    }
    Caption {
        anchors.verticalCenter: parent.verticalCenter
        text: Qt.formatDateTime(clock.date, "ddd d MMM")
    }
}
