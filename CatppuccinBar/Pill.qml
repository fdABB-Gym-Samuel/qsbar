import QtQuick

// A bar cell: a dim icon, an optional printed caption, and the reading in
// split-flap cells. The tone colours it: normal readings are plain letters,
// "attention" and "alarm" light the icon and letters, "off" prints it grey.
// Emits clicked() / wheel() so widgets can open popups or adjust values.
Item {
    id: pill

    property string icon: ""
    property string label: ""
    property string caption: ""            // printed label before the flaps ("CPU")
    property string tone: ""               // "" -> read from accent (older plugins)
    property color accent: Theme.letter
    property color labelColor: Theme.letter  // kept for older plugins; the tone decides
    property int iconSize: Theme.iconSize
    property int cells: 0                  // pad the flaps to this many cells
    property int maxCells: 10              // cut longer readings (names) to this many
    property bool active: false            // while its popup is open
    property bool interactive: true

    signal clicked()
    signal wheel(var event)

    readonly property string effectiveTone: tone !== "" ? tone : Theme.toneFromAccent(accent)
    readonly property color ink: Theme.toneColor(effectiveTone)
    readonly property bool hovered: interactive && mouse.containsMouse

    implicitHeight: Theme.pillHeight
    implicitWidth: row.implicitWidth + 8

    Rectangle {
        anchors.fill: parent
        radius: Theme.cellRadius
        color: Theme.rule
        opacity: pill.active ? 1 : pill.hovered ? 0.6 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 5

        Text {
            visible: pill.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: pill.icon
            color: pill.effectiveTone === "normal" ? Theme.subtext0 : pill.ink
            font.family: Theme.iconFont
            font.pixelSize: pill.iconSize
            Behavior on color { ColorAnimation { duration: Theme.anim } }
        }
        Caption {
            visible: pill.caption !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: pill.caption
        }
        FlapText {
            visible: pill.label !== ""
            anchors.verticalCenter: parent.verticalCenter
            text: pill.label
            dims: Theme.flapBar
            ink: pill.ink
            cells: pill.cells
            alignRight: true
            maxCells: pill.maxCells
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
