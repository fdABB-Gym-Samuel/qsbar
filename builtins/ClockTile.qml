import Quickshell
import QtQuick
import CatppuccinBar

// The time in big flap cells under a printed date line (weekday, date, week).
// The cells shrink to fit the tile; the date line goes when there is no room.
Tile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // ISO 8601 week number (Qt's date formats have none).
    function isoWeek(d) {
        const t = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()));
        const day = t.getUTCDay() || 7;
        t.setUTCDate(t.getUTCDate() + 4 - day);
        const jan1 = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
        return Math.ceil(((t - jan1) / 86400000 + 1) / 7);
    }

    readonly property int captionH: 30
    readonly property real timeW: 4 * (Theme.flapBig[0] + 7) + 40
    readonly property bool dated: height - 2 * Theme.tilePad >= Theme.flapBig[1] * 0.6 + captionH
    readonly property real k: Math.min(1, (height - 2 * Theme.tilePad - (dated ? captionH : 0)) / Theme.flapBig[1],
                                          (width - 2 * Theme.tilePad) / timeW)
    readonly property var big: [Math.round(Theme.flapBig[0] * k), Math.round(Theme.flapBig[1] * k), Math.round(Theme.flapBig[2] * k)]
    clip: true

    Item {
        visible: root.dated
        x: Theme.tilePad
        y: Theme.tilePad
        width: root.width - 2 * Theme.tilePad
        height: root.captionH
        Caption {
            anchors.left: parent.left
            anchors.top: parent.top
            text: Qt.formatDateTime(clock.date, "dddd d MMMM")
        }
        Caption {
            anchors.right: parent.right
            anchors.top: parent.top
            text: "wk " + root.isoWeek(clock.date)
        }
    }

    Row {
        x: Theme.tilePad
        y: root.dated ? Theme.tilePad + root.captionH + Math.max(0, (root.height - 2 * Theme.tilePad - root.captionH - height) / 2)
                      : Math.round((root.height - height) / 2)
        spacing: Math.round(10 * root.k)
        FlapText { text: Qt.formatDateTime(clock.date, "HH"); dims: root.big }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            spacing: Math.round(16 * root.k)
            Repeater {
                model: 2
                Rectangle { width: Math.round(9 * root.k); height: width; radius: 1; color: Theme.caption }
            }
        }
        FlapText { text: Qt.formatDateTime(clock.date, "mm"); dims: root.big }
    }
}
