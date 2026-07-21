import QtQuick
import "../config"

// A label on the left, a value on the right — one line in a detail popup.
Item {
    id: r
    property string label: ""
    property string value: ""
    property color valueColor: Theme.text

    width: parent ? parent.width : 220
    implicitHeight: 20

    Text {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: r.label
        color: Theme.subtext0
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
    }

    Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: undefined
        text: r.value
        color: r.valueColor
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        font.bold: true
        elide: Text.ElideLeft
        horizontalAlignment: Text.AlignRight
        width: Math.min(implicitWidth, r.width * 0.65)
    }
}
