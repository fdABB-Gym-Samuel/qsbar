import QtQuick

// A word in split-flap cells, one cell per character. Changed characters flip
// in a short left-to-right cascade. `cells` pads to a fixed width so columns
// line up (numbers pad on the left with `alignRight`); text longer than
// `maxCells` is cut, as a board would.
Row {
    id: word

    property string text: ""
    property var dims: Theme.flapRow
    property color ink: Theme.letter
    property int cells: 0
    property int maxCells: 12
    property bool alignRight: false

    readonly property string shown: {
        let t = String(text).toUpperCase();
        if (t.length > maxCells) t = t.slice(0, maxCells);
        const pad = Math.max(0, cells - t.length);
        return alignRight ? " ".repeat(pad) + t : t + " ".repeat(pad);
    }

    spacing: Math.max(1, Math.round(dims[0] / 12))

    Repeater {
        model: word.shown.length
        Flap {
            required property int index
            ch: word.shown.charAt(index)
            dims: word.dims
            ink: word.ink
            delay: index * 28
        }
    }
}
