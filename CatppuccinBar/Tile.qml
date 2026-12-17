import QtQuick

// A region of a dashboard panel. The panel frame is drawn behind its tiles; a
// tile only adds the rules that separate it from the tile above or to the
// left inside the same panel.
Rectangle {
    id: region
    property bool ruled: true

    // tile -> slot loader -> grid cell, which knows where the tile sits in its panel.
    readonly property var gridCell: parent ? parent.parent : null
    readonly property bool ruleTop: ruled && gridCell !== null && gridCell.atPanelTop === false
    readonly property bool ruleLeft: ruled && gridCell !== null && gridCell.atPanelLeft === false

    color: "transparent"

    Rectangle {
        visible: region.ruleTop
        x: Theme.tilePad
        width: parent.width - 2 * Theme.tilePad
        height: 1
        color: Theme.rule
    }
    Rectangle {
        visible: region.ruleLeft
        y: Theme.tilePad
        width: 1
        height: parent.height - 2 * Theme.tilePad
        color: Theme.rule
    }
}
