import QtQuick
import "../config"

// An interactive data area for the dashboard: a labelled icon in the corner, a
// big value, an optional slim meter, and hover/active affordances. Emits
// clicked()/wheel() so it can drive the same detail popups the bar pills do.
Tile {
    id: tile

    property string icon: ""
    property string label: ""
    property string value: "—"
    property color accent: Theme.mauve
    property real fill: -1        // 0..1 -> show a meter; < 0 -> hide it
    property bool interactive: true
    property bool active: false   // highlight while its popup is open

    signal clicked()
    signal wheel(var event)

    readonly property bool hovered: interactive && ma.containsMouse

    // Hover/active lift: a touch brighter, with an accent border while open.
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b,
                   active || hovered ? Math.min(1, Theme.tileOpacity + 0.06) : Theme.tileOpacity)
    border.width: active ? 2 : 1
    border.color: active ? tile.accent
        : hovered ? Theme.surface1
        : Qt.rgba(Theme.surface0.r, Theme.surface0.g, Theme.surface0.b, 0.8)
    Behavior on color { ColorAnimation { duration: Theme.anim } }
    Behavior on border.color { ColorAnimation { duration: Theme.anim } }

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

    MouseArea {
        id: ma
        anchors.fill: parent
        enabled: tile.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: tile.clicked()
        onWheel: (w) => tile.wheel(w)
    }
}
