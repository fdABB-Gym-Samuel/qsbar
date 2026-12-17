import QtQuick

// One choice in a popup list (an audio device, a Bluetooth device, a Wi-Fi
// network), ruled like a board row: icon, printed name, then whatever the row
// adds on the right (a badge, a spinner). The current choice is lettered and
// checked; the others are dimmer. Hover fills the row.
Item {
    id: row

    property string icon: ""
    property string text: ""
    property bool current: false
    property bool first: false          // no rule above the first row
    property color iconColor: current ? Theme.letter : Theme.caption
    default property alias trailing: extras.data
    signal clicked()

    width: parent ? parent.width : 300
    height: 44

    Rectangle { visible: !row.first; width: parent.width; height: 1; color: Theme.rule }
    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 1
        radius: Theme.cellRadius
        color: Theme.rule
        opacity: ma.containsMouse ? 0.7 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim } }
    }

    Text {
        id: glyph
        x: 6
        width: 24
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        text: row.icon
        color: row.iconColor
        font.family: Theme.iconFont
        font.pixelSize: 20
    }
    Text {
        anchors.left: glyph.right
        anchors.leftMargin: 10
        anchors.right: extras.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        text: row.text
        elide: Text.ElideRight
        color: row.current ? Theme.letter : Theme.subtext0
        font.family: Theme.font
        font.weight: row.current ? Font.DemiBold : Font.Medium
        font.pixelSize: Theme.fontSize
        font.letterSpacing: 1
        font.capitalization: Font.AllUppercase
    }
    Row {
        id: extras
        anchors.right: check.left
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
    }
    Text {
        id: check
        anchors.right: parent.right
        anchors.rightMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        width: row.current ? implicitWidth : 0
        visible: row.current
        text: Theme.icons.check
        color: Theme.letter
        font.family: Theme.iconFont
        font.pixelSize: 20
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: row.clicked()
    }
}
