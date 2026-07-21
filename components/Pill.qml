import QtQuick
import QtQuick.Layouts
import "../config"

// A bar widget: icon glyph + text label. No background — widgets are set
// apart by separators in the bar. Lights up on hover / while its popup is open.
// Emits clicked() / wheel() so widgets can open popups or adjust values.
Item {
    id: pill

    property string icon: ""
    property string label: ""
    property color accent: Theme.mauve
    property color labelColor: Theme.text
    property int iconSize: Theme.iconSize  // per-pill override (battery glyph is tall)
    property bool active: false            // highlight while its popup is open
    property bool interactive: true

    signal clicked()
    signal wheel(var event)

    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth
    opacity: !interactive || active || mouse.containsMouse ? 1.0 : 0.8
    Behavior on opacity { NumberAnimation { duration: Theme.anim } }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 7

        Text {
            visible: pill.icon !== ""
            text: pill.icon
            color: pill.accent
            font.family: Theme.font
            font.pixelSize: pill.iconSize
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

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: pill.interactive
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onClicked: pill.clicked()
        onWheel: (w) => pill.wheel(w)
    }
}
