import QtQuick
import "../config"

// A small ring + orbiting dot. Drawn (not a rotated glyph) so it spins cleanly
// around its true centre instead of wobbling.
Item {
    id: spinner
    property color color: Theme.subtext0
    property int size: 15
    property bool running: true

    implicitWidth: size
    implicitHeight: size

    readonly property real _bw: Math.max(2, size * 0.12)
    readonly property real _dot: Math.max(4, size * 0.30)

    // faint track ring
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: spinner._bw
        border.color: Qt.rgba(spinner.color.r, spinner.color.g, spinner.color.b, 0.25)
    }

    // the moving head, centred on the ring stroke at the top
    Rectangle {
        width: spinner._dot
        height: spinner._dot
        radius: width / 2
        color: spinner.color
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: (spinner._bw - spinner._dot) / 2
    }

    RotationAnimation on rotation {
        running: spinner.running && spinner.visible
        from: 0
        to: 360
        duration: 850
        loops: Animation.Infinite
    }
}
