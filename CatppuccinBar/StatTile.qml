import QtQuick

// A row on the board: lamp, icon, printed name, the reading in flap cells, a
// segmented meter when there is room, and a status word. Emits clicked() /
// wheel() so it can drive the same detail popups the bar cells do.
Tile {
    id: tile

    property string icon: ""
    property string label: ""
    property string value: "—"
    property string status: ""             // right-hand status word ("CHARGING")
    property string tone: ""               // "" -> read from accent (older plugins)
    property color accent: Theme.letter
    property real fill: -1                 // 0..1 -> segmented meter; < 0 -> none
    property int cells: 4                  // pad the reading to this many cells
    property bool interactive: true
    property bool active: false            // while its popup is open

    signal clicked()
    signal wheel(var event)

    readonly property string effectiveTone: tone !== "" ? tone : Theme.toneFromAccent(accent)
    readonly property color ink: Theme.toneColor(effectiveTone)
    readonly property bool hovered: interactive && ma.containsMouse
    // What fits: the meter from 380px, the icon and status word from 540px.
    readonly property bool showMeter: fill >= 0 && width >= 380
    readonly property bool wide: width >= 540
    // Narrow regions (a custom grid) stack the row: name, reading, status.
    readonly property bool compact: width < 300

    clip: true

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: 1
        color: Theme.rule
        opacity: tile.active ? 0.9 : tile.hovered ? 0.45 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.anim } }
    }

    Item {
        anchors.fill: parent
        visible: !tile.compact

        Lamp {
            id: lamp
            x: Theme.tilePad
            anchors.verticalCenter: parent.verticalCenter
            tone: tile.effectiveTone
        }
        Text {
            id: glyph
            anchors.left: lamp.right
            anchors.leftMargin: tile.wide ? 12 : 0
            anchors.verticalCenter: parent.verticalCenter
            visible: tile.wide
            width: tile.wide ? 22 : 0
            horizontalAlignment: Text.AlignHCenter
            text: tile.icon
            color: tile.effectiveTone === "normal" ? Theme.caption : tile.ink
            font.family: Theme.iconFont
            font.pixelSize: 19
        }
        Text {
            id: name
            anchors.left: glyph.right
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: tile.width >= 380 ? 118 : Math.max(60, tile.width * 0.3)
            text: tile.label
            elide: Text.ElideRight
            color: tile.effectiveTone === "off" ? Theme.offInk : tile.effectiveTone === "normal" ? Theme.letter : tile.ink
            font.family: Theme.font
            font.weight: Font.Medium
            font.pixelSize: Theme.fontSizeLarge
            font.letterSpacing: Theme.tracking
            font.capitalization: Font.AllUppercase
        }
        FlapText {
            id: reading
            anchors.left: name.right
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: tile.value
            dims: Theme.flapRow
            ink: tile.ink
            cells: tile.cells
            alignRight: true
            maxCells: Math.max(3, Math.floor((tile.width - name.x - name.width - Theme.tilePad - (tile.wide ? 130 : 8)) / (Theme.flapRow[0] + 2)))
        }
        Meter {
            anchors.left: reading.right
            anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            visible: tile.showMeter
            width: Math.min(110, tile.width - x - Theme.tilePad - (tile.wide ? 130 : 0))
            value: tile.fill
            tone: tile.effectiveTone
        }
        Caption {
            visible: tile.wide
            anchors.right: parent.right
            anchors.rightMargin: Theme.tilePad
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, 150)
            elide: Text.ElideRight
            horizontalAlignment: Text.AlignRight
            text: tile.status
            color: tile.effectiveTone === "normal" ? Theme.caption : tile.ink
            font.pixelSize: Theme.fontSizeSmall
        }

    }

    Column {
        visible: tile.compact
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: Theme.tilePad
        anchors.rightMargin: Theme.tilePad
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Row {
            spacing: 6
            Lamp { anchors.verticalCenter: parent.verticalCenter; tone: tile.effectiveTone }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tile.icon
                color: tile.effectiveTone === "normal" ? Theme.caption : tile.ink
                font.family: Theme.iconFont
                font.pixelSize: 15
            }
            Caption {
                anchors.verticalCenter: parent.verticalCenter
                text: tile.label
                color: tile.effectiveTone === "off" ? Theme.offInk : Theme.letter
            }
        }
        FlapText {
            text: tile.value
            dims: Theme.flapRow
            ink: tile.ink
            maxCells: Math.max(2, Math.floor((tile.width - 2 * Theme.tilePad) / (Theme.flapRow[0] + 2)))
        }
        Caption {
            width: parent.width
            elide: Text.ElideRight
            visible: tile.status !== "" && tile.height >= 96
            text: tile.status
            color: tile.effectiveTone === "normal" ? Theme.caption : tile.ink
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
