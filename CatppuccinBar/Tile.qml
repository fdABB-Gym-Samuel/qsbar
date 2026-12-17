import QtQuick

// A region of the dashboard board. The board frame is drawn behind the whole
// grid; a tile only adds the rule that separates it from the region above.
Rectangle {
    id: region
    property bool ruled: true

    // tile -> slot loader -> grid cell: rule only below the first row.
    readonly property var gridCell: parent ? parent.parent : null

    color: "transparent"

    Rectangle {
        visible: region.ruled && region.gridCell !== null && region.gridCell.y > 1
        width: parent.width
        height: 1
        color: Theme.rule
    }
}
