import QtQuick

// A printed label on the left, the value on the right: one ruled line in a popup.
Item {
    id: r
    property string label: ""
    property string value: ""
    property color valueColor: Theme.letter

    width: parent ? parent.width : 220
    implicitHeight: 36

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Theme.rule }

    Caption {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        text: r.label
    }

    Text {
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        text: r.value
        color: Theme.toneColor(Theme.toneFromAccent(r.valueColor))
        font.family: Theme.font
        font.weight: Font.Medium
        font.pixelSize: Theme.fontSize
        font.letterSpacing: 1
        elide: Text.ElideLeft
        horizontalAlignment: Text.AlignRight
        width: Math.min(implicitWidth, r.width * 0.65)
    }
}
