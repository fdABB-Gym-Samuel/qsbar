import QtQuick

// A segmented level: lit segments are the value, the rest stay dark. value is
// 0..1. The tone colours the lit segments (or pass `fill` from older code).
Item {
    id: meter

    property real value: 0
    property string tone: ""
    property color fill: Theme.letter
    property int segments: 10

    readonly property color lit: Theme.toneColor(tone !== "" ? tone : Theme.toneFromAccent(fill))
    readonly property int litCount: Math.round(Math.max(0, Math.min(1, value)) * segments)

    implicitWidth: 200
    implicitHeight: 8

    Row {
        anchors.fill: parent
        spacing: 2
        Repeater {
            model: meter.segments
            Rectangle {
                required property int index
                width: (meter.width - 2 * (meter.segments - 1)) / meter.segments
                height: meter.height
                radius: 1
                color: index < meter.litCount ? meter.lit : Theme.rule
                Behavior on color { ColorAnimation { duration: Theme.anim } }
            }
        }
    }
}
