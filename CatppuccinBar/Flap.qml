import QtQuick

// One split-flap cell: a dark face, a hinge seam across the middle and one
// painted letter. When the letter changes, the top half of the old letter
// falls forward and the bottom half of the new one swings down into place.
// Nothing moves while the letter stays the same.
Item {
    id: cell

    property string ch: " "
    property var dims: Theme.flapRow       // [width, height, letter size]
    property color ink: Theme.letter
    property int delay: 0                   // ms before this cell starts (cascade)

    implicitWidth: dims[0]
    implicitHeight: dims[1]

    readonly property real half: height / 2
    // The letter the static bottom half still shows until the flip lands.
    property string prev: ch
    property real fall: 0      // top flap angle, 0 -> 90 (folds toward the viewer)
    property real rise: -90    // bottom flap angle, -90 -> 0
    property bool flipping: false

    onChChanged: {
        if (Theme.flipMs <= 0 || !cell.visible) { flip.stop(); settle(); return; }
        flip.restart();
    }
    function settle() { prev = ch; flipping = false; fall = 0; rise = -90; }

    SequentialAnimation {
        id: flip
        PauseAnimation { duration: cell.delay }
        ScriptAction { script: { cell.flipping = true; cell.fall = 0; cell.rise = -90; } }
        NumberAnimation { target: cell; property: "fall"; to: 90; duration: Theme.flipMs; easing.type: Easing.InQuad }
        NumberAnimation { target: cell; property: "rise"; to: 0; duration: Theme.flipMs; easing.type: Easing.OutBounce }
        ScriptAction { script: cell.settle() }
    }

    // A half of the cell showing the top or bottom half of a letter.
    component HalfFace: Item {
        property bool upper: true
        property string letter: " "
        width: cell.width
        height: cell.half
        y: upper ? 0 : cell.half
        clip: true
        Rectangle {
            width: cell.width
            height: cell.height
            y: parent.upper ? 0 : -cell.half
            radius: Theme.cellRadius
            color: parent.upper ? Theme.flapTop : Theme.flap
            Text {
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: parent.parent.letter
                color: cell.ink
                font.family: Theme.font
                font.weight: Font.DemiBold
                font.pixelSize: cell.dims[2]
                font.capitalization: Font.AllUppercase
            }
        }
    }

    // Static halves: new letter on top, old letter below until the flip lands.
    HalfFace { upper: true; letter: cell.ch }
    HalfFace { upper: false; letter: cell.prev }

    // The falling top flap (old letter) and the rising bottom flap (new letter).
    HalfFace {
        upper: true
        letter: cell.prev
        visible: cell.flipping && cell.fall < 90
        transform: Rotation { origin.x: cell.width / 2; origin.y: cell.half; axis { x: 1; y: 0; z: 0 } angle: -cell.fall }
    }
    HalfFace {
        upper: false
        letter: cell.ch
        visible: cell.flipping && cell.fall >= 90
        transform: Rotation { origin.x: cell.width / 2; origin.y: 0; axis { x: 1; y: 0; z: 0 } angle: -cell.rise }
    }

    // The hinge seam.
    Rectangle {
        width: parent.width
        height: Math.max(1, Math.round(cell.height / 28))
        y: Math.round(cell.half - height / 2)
        color: Theme.seam
    }
}
