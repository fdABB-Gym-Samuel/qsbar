import QtQuick
import "../config"

// A slim rounded progress bar. value is 0..1.
Rectangle {
    id: meter
    property real value: 0
    property color fill: Theme.mauve

    implicitHeight: 6
    implicitWidth: 200
    radius: height / 2
    color: Theme.surface0

    Rectangle {
        width: Math.max(0, Math.min(1, meter.value)) * meter.width
        height: meter.height
        radius: height / 2
        color: meter.fill
        Behavior on width { NumberAnimation { duration: Theme.anim } }
    }
}
