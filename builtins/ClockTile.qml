import Quickshell
import QtQuick
import CatppuccinBar

// The dashboard's big clock: time proudly centered, date underneath.
Tile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        anchors.centerIn: parent
        spacing: 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.width - 2 * Theme.tilePad
            horizontalAlignment: Text.AlignHCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.clockBigSize
            font.bold: true
            fontSizeMode: Text.HorizontalFit
            minimumPixelSize: 30
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "dddd d MMMM")
            color: Theme.subtext0
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }
}
