import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "../config"

// Hyprland workspace pills. Active one widens and glows mauve.
// Remove this from Bar.qml if you don't want it.
RowLayout {
    id: root
    spacing: 6

    Repeater {
        model: Hyprland.workspaces

        delegate: Rectangle {
            id: ws
            required property var modelData

            readonly property bool active: Hyprland.focusedWorkspace
                ? Hyprland.focusedWorkspace.id === modelData.id
                : false

            implicitHeight: 16
            implicitWidth: active ? 26 : 16
            radius: height / 2
            color: active ? Theme.mauve
                          : (mouse.containsMouse ? Theme.surface2 : Theme.surface1)

            Behavior on implicitWidth { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: Theme.anim } }

            Text {
                anchors.centerIn: parent
                text: ws.modelData.name
                visible: ws.active
                color: Theme.crust
                font.family: Theme.font
                font.pixelSize: 11
                font.bold: true
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch("workspace " + ws.modelData.id)
            }
        }
    }
}
