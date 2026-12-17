import QtQuick

// An on/off switch read like the board: the state in flap cells, "ON" in
// letters, "OFF" printed grey. Click flips it (and the flaps).
Rectangle {
    id: sw

    property bool checked: false
    property bool available: true          // false: nothing to switch; prints NONE, ignores clicks
    signal toggled()

    implicitWidth: flaps.implicitWidth + 10
    implicitHeight: flaps.implicitHeight + 8
    radius: Theme.cellRadius
    color: ma.containsMouse && available ? Theme.rule : "transparent"
    border.width: 1
    border.color: Theme.rule
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    FlapText {
        id: flaps
        anchors.centerIn: parent
        text: !sw.available ? "none" : sw.checked ? "on" : "off"
        cells: 3
        dims: Theme.flapBar
        ink: sw.checked && sw.available ? Theme.letter : Theme.offInk
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: sw.available
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled()
    }
}
