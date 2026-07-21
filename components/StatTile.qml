import QtQuick
import "../config"

// A data area for the expanded square: a labelled icon in the corner, a big
// value, and an optional slim meter along the bottom.
Tile {
    id: tile

    property string icon: ""
    property string label: ""
    property string value: "—"
    property color accent: Theme.mauve
    property real fill: -1        // 0..1 -> show a meter; < 0 -> hide it

    // Header: icon + label
    Row {
        id: header
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: Theme.tilePad
        anchors.topMargin: Theme.tilePad
        spacing: 7

        Text {
            text: tile.icon
            color: tile.accent
            font.family: Theme.font
            font.pixelSize: 19
            Behavior on color { ColorAnimation { duration: Theme.anim } }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: tile.label
            color: Theme.subtext0
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.bold: true
        }
    }

    // Big value, occupying (and centered in) the space between the header and the
    // meter. Anchoring to both edges makes it structurally impossible to overlap
    // the icon/label above or the meter below, however short the tile gets.
    Text {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: meter.visible ? meter.top : parent.bottom
        anchors.leftMargin: Theme.tilePad
        anchors.rightMargin: Theme.tilePad
        anchors.topMargin: 4
        anchors.bottomMargin: meter.visible ? 8 : Theme.tilePad
        verticalAlignment: Text.AlignVCenter
        text: tile.value
        color: Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeLarge
        font.bold: true
        elide: Text.ElideRight
    }

    Rectangle {
        id: meter
        visible: tile.fill >= 0
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: Theme.tilePad
        anchors.rightMargin: Theme.tilePad
        anchors.bottomMargin: Theme.tilePad
        height: 5
        radius: 2.5
        color: Theme.surface0

        Rectangle {
            width: Math.max(0, Math.min(1, tile.fill)) * parent.width
            height: parent.height
            radius: parent.radius
            color: tile.accent
            Behavior on width { NumberAnimation { duration: Theme.anim } }
            Behavior on color { ColorAnimation { duration: Theme.anim } }
        }
    }
}
