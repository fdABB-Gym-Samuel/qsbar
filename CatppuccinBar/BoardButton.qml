import QtQuick

// A button on the board: outlined, printed caps, an optional icon. `tone`
// colours the outline and lettering ("attention" for the action that undoes
// a warning, e.g. Unmute). Fills with the rule colour on hover.
Rectangle {
    id: button

    property string text: ""
    property string icon: ""
    property string tone: "normal"
    property bool enabled: true
    signal clicked()

    readonly property color ink: !enabled ? Theme.offInk : Theme.toneColor(tone)

    implicitWidth: row.implicitWidth + 28
    implicitHeight: 32
    radius: Theme.cellRadius
    color: ma.containsMouse && enabled ? Theme.rule : "transparent"
    border.width: 1
    border.color: ink
    Behavior on color { ColorAnimation { duration: Theme.anim } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Text {
            visible: button.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: button.icon
            color: button.ink
            font.family: Theme.iconFont
            font.pixelSize: 16
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: button.text
            color: button.ink
            font.family: Theme.font
            font.weight: Font.DemiBold
            font.pixelSize: Theme.fontSize
            font.letterSpacing: Theme.tracking
            font.capitalization: Font.AllUppercase
        }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        hoverEnabled: true
        enabled: button.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: button.clicked()
    }
}
