import Quickshell
import QtQuick
import CatppuccinBar

// This month as a printed timetable: weekday heads, the days in rows, today
// in a flap cell. Scroll to page through months; click to come back to today.
Tile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    SystemClock { id: clock; precision: SystemClock.Hours }

    property int offset: 0            // months away from today's
    WheelSteps { id: steps; cooldown: 280 }   // one month per notch or flick
    onExpandedChanged: offset = 0     // a fresh look starts at this month

    readonly property date shownMonth: new Date(clock.date.getFullYear(), clock.date.getMonth() + offset, 1)
    readonly property int lead: (shownMonth.getDay() + 6) % 7      // Monday first
    readonly property int days: new Date(shownMonth.getFullYear(), shownMonth.getMonth() + 1, 0).getDate()
    readonly property int weeks: Math.ceil((lead + days) / 7)
    readonly property int today: offset === 0 ? clock.date.getDate() : -1

    readonly property real cellW: (width - 2 * Theme.tilePad) / 7
    readonly property real cellH: Math.min(36, (height - 2 * Theme.tilePad - 54) / Math.max(5, weeks))
    clip: true

    Caption {
        x: Theme.tilePad
        y: Theme.tilePad
        text: Qt.formatDateTime(root.shownMonth, "MMMM yyyy")
        color: root.offset === 0 ? Theme.caption : Theme.letter
    }

    Grid {
        x: Theme.tilePad
        y: Theme.tilePad + 30
        columns: 7

        Repeater {
            model: ["mo", "tu", "we", "th", "fr", "sa", "su"]
            Caption {
                required property string modelData
                width: root.cellW
                height: 24
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                font.pixelSize: 12
            }
        }
        Repeater {
            model: root.weeks * 7
            Item {
                required property int index
                readonly property int day: index - root.lead + 1
                readonly property bool real: day >= 1 && day <= root.days
                width: root.cellW
                height: root.cellH
                Rectangle {
                    anchors.centerIn: parent
                    visible: parent.real && parent.day === root.today
                    width: Math.min(parent.width - 6, 40)
                    height: parent.height - 4
                    radius: Theme.cellRadius
                    color: Theme.flap
                    border.width: 1
                    border.color: Theme.letter
                }
                Text {
                    anchors.centerIn: parent
                    visible: parent.real
                    text: parent.day
                    color: parent.day === root.today ? Theme.letter : Theme.subtext0
                    font.family: Theme.font
                    font.weight: parent.day === root.today ? Font.DemiBold : Font.Medium
                    font.pixelSize: Theme.fontSize
                    font.features: { "tnum": 1 }
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        onClicked: root.offset = 0
        onWheel: (w) => { const n = steps.take(w); if (n) root.offset -= n; }
    }
}
