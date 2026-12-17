import Quickshell
import QtQuick
import CatppuccinBar

// The board's header: the time in big flap cells, the date printed beside it.
Tile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""
    ruled: false

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // ISO 8601 week number (Qt's date formats have none).
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        const jan1 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - jan1) / 86400000 + 1) / 7);
    }

    // Shrink the big cells to fit; the date goes beside the time when there is
    // room, below it when the region is tall enough, and is left out otherwise.
    readonly property real timeW: 4 * (Theme.flapBig[0] + 5) + 28
    readonly property real k: Math.min(1, (height - 16) / Theme.flapBig[1], (width - 2 * Theme.tilePad) / timeW)
    readonly property bool dateBeside: width - 2 * Theme.tilePad - timeW * k >= 150
    readonly property bool dateBelow: !dateBeside && height - Theme.flapBig[1] * k >= 110
    clip: true
    readonly property var big: [Math.round(Theme.flapBig[0] * k), Math.round(Theme.flapBig[1] * k), Math.round(Theme.flapBig[2] * k)]

    Row {
        id: time
        x: root.dateBeside ? Theme.tilePad : Math.round((root.width - width) / 2)
        y: root.dateBelow ? Theme.tilePad : Math.round((root.height - height) / 2)
        spacing: Math.round(10 * root.k)
        FlapText { text: Qt.formatDateTime(clock.date, "HH"); dims: root.big }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(14 * root.k)
            Repeater {
                model: 2
                Rectangle { width: Math.round(8 * root.k); height: width; radius: 1; color: Theme.caption }
            }
        }
        FlapText { text: Qt.formatDateTime(clock.date, "mm"); dims: root.big }
    }

    Column {
        visible: root.dateBeside || root.dateBelow
        x: root.dateBeside ? root.width - Theme.tilePad - width : Math.round((root.width - width) / 2)
        y: root.dateBeside ? Math.round((root.height - height) / 2) : time.y + time.height + 10
        spacing: root.dateBeside ? 4 : 0
        Repeater {
            model: [Qt.formatDateTime(clock.date, "dddd"), Qt.formatDateTime(clock.date, "d MMMM"),
                    "week " + root.isoWeek(clock.date)]
            Text {
                required property string modelData
                anchors.right: root.dateBeside ? parent.right : undefined
                anchors.horizontalCenter: root.dateBeside ? undefined : parent.horizontalCenter
                text: modelData
                color: Theme.subtext0
                font.family: Theme.font
                font.weight: Font.Medium
                font.pixelSize: root.dateBeside ? Theme.fontSizeLarge + 2 : Theme.fontSize
                font.letterSpacing: 2
                font.capitalization: Font.AllUppercase
            }
        }
    }
}
