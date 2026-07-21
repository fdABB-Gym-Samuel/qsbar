import QtQuick
import QtQuick.Layouts
import "../config"

// A rounded "pill": an icon glyph + a text label on a soft surface.
// Extra children (e.g. a MouseArea) can be added directly and will fill the pill.
Rectangle {
    id: pill

    property string icon: ""              // Nerd Font glyph, e.g. ""
    property string label: ""             // text to the right of the icon
    property color accent: Theme.mauve    // icon colour
    property color labelColor: Theme.text

    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth + 18
    radius: Theme.pillRadius
    color: Theme.surface0

    // subtle hover lift
    property bool hovered: false
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Text {
            visible: pill.icon !== ""
            text: pill.icon
            color: pill.accent
            font.family: Theme.font
            font.pixelSize: Theme.iconSize
            Behavior on color { ColorAnimation { duration: Theme.anim } }
        }

        Text {
            visible: pill.label !== ""
            text: pill.label
            color: pill.labelColor
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }
    }
}
