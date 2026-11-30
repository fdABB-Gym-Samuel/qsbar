import Quickshell
import QtQuick
import QtQuick.Layouts
import CatppuccinBar

// Centered clock + date. Uses Quickshell's SystemClock (ticks on the minute).
RowLayout {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""
    spacing: 9

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        text: Theme.icons.clock
        color: Theme.mauve
        font.family: Theme.font
        font.pixelSize: Theme.iconSizeSmall
    }

    Text {
        text: Qt.formatDateTime(clock.date, "HH:mm")
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.bold: true
    }

    Rectangle { implicitWidth: 1; implicitHeight: 13; color: Theme.surface2; radius: 1 }

    Text {
        text: Qt.formatDateTime(clock.date, "ddd d MMM")
        color: Theme.subtext0
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
}
