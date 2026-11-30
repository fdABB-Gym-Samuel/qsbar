import Quickshell
import QtQuick
import QtQuick.Layouts
import CatppuccinBar

// Centered clock + date. Uses Quickshell's SystemClock (ticks on the minute).
RowLayout {
    id: root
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
