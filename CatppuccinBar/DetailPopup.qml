import Quickshell
import QtQuick

// A detail card anchored below a bar cell or board row: the board frame, a
// printed header and a rule. Put rows and controls directly inside; they
// stack under the header.
PopupWindow {
    id: popup

    property Item anchorItem
    property int contentWidth: 300
    property string title: ""
    property string headerIcon: ""
    property color headerColor: Theme.letter
    default property alias body: col.data

    // Open state is owned by PopupManager, so only one popup shows at a time.
    readonly property bool isOpen: PopupManager.current === popup
    readonly property string headerTone: Theme.toneFromAccent(headerColor)

    // Open toward the middle of the screen, edge-aligned with the cell, so a
    // popup from a right-hand cell never runs past the bar's margin.
    readonly property bool fromRight: {
        if (!isOpen || !anchorItem || !anchorItem.Window.window) return false;
        return anchorItem.mapToItem(null, anchorItem.width / 2, 0).x > anchorItem.Window.window.width / 2;
    }
    anchor.item: anchorItem
    anchor.edges: Edges.Bottom | (fromRight ? Edges.Right : Edges.Left)
    anchor.gravity: Edges.Bottom | (fromRight ? Edges.Left : Edges.Right)
    anchor.margins.top: 8

    implicitWidth: contentWidth
    implicitHeight: card.implicitHeight
    color: "transparent"
    visible: isOpen

    // Development: CATPPUCCIN_BAR_POPUP=<title> opens that popup at start
    // (for screenshots); only the copy whose anchor is on screen opens.
    Timer {
        interval: 900
        running: (Quickshell.env("CATPPUCCIN_BAR_POPUP") ?? "") !== ""
        onTriggered: {
            if (Quickshell.env("CATPPUCCIN_BAR_POPUP").toLowerCase() === popup.title.toLowerCase()
                && popup.anchorItem && popup.anchorItem.visible && PopupManager.current === null)
                PopupManager.current = popup;
        }
    }

    Rectangle {
        id: card
        anchors.fill: parent
        radius: Theme.popupRadius
        color: Qt.rgba(Theme.board.r, Theme.board.g, Theme.board.b, Theme.popupOpacity)
        border.width: 1
        border.color: Theme.rule
        implicitHeight: col.implicitHeight + Theme.popupPad * 2

        Column {
            id: col
            x: Theme.popupPad
            y: Theme.popupPad
            width: parent.width - Theme.popupPad * 2
            spacing: 12

            Row {
                width: parent.width
                spacing: 8
                Text {
                    text: popup.headerIcon
                    color: popup.headerTone === "normal" ? Theme.subtext0 : Theme.toneColor(popup.headerTone)
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.iconSizeLarge
                    anchors.verticalCenter: parent.verticalCenter
                }
                Caption {
                    text: popup.title
                    color: Theme.letter
                    font.pixelSize: Theme.fontSizeSmall
                    font.letterSpacing: 2
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Rectangle { width: parent.width; height: 1; color: Theme.rule }
        }
    }
}
