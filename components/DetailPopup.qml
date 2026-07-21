import Quickshell
import QtQuick
import "../config"

// A styled popup card anchored below a bar widget.
// Put row/meter children directly inside; they stack under the header.
PopupWindow {
    id: popup

    property Item anchorItem
    property int contentWidth: 300
    property string title: ""
    property string headerIcon: ""
    property color headerColor: Theme.mauve
    default property alias body: col.data

    // Open state is owned by PopupManager, so only one popup shows at a time.
    readonly property bool isOpen: PopupManager.current === popup

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: 10

    implicitWidth: contentWidth
    implicitHeight: card.implicitHeight
    color: "transparent"
    visible: isOpen

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.popupRadius
        color: Qt.rgba(Theme.mantle.r, Theme.mantle.g, Theme.mantle.b, Theme.popupOpacity)
        border.width: 1
        border.color: Theme.surface1
        implicitHeight: col.implicitHeight + Theme.popupPad * 2

        Column {
            id: col
            x: Theme.popupPad
            y: Theme.popupPad
            width: parent.width - Theme.popupPad * 2
            spacing: 11

            Row {
                width: parent.width
                spacing: 9
                Text {
                    text: popup.headerIcon
                    color: popup.headerColor
                    font.family: Theme.font
                    font.pixelSize: Theme.iconSizeLarge
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: popup.title
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeLarge
                    font.bold: true
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.surface0 }
        }
    }
}
