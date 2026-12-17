import QtQuick
import CatppuccinBar
import "../CatppuccinBar/layout.mjs" as Layout

// The expanded dashboard: configured tiles placed on a grid
// (Config.dashboard: width, height, columns, rows, gap, tiles[]).
// A tile with `ifHidden` takes other geometry while the named tile is hidden.
Item {
    id: grid

    property var screen: null
    property bool expanded: false

    // The grid lays tiles out inside the board frame's margin.
    readonly property var cfg: {
        const d = Config.dashboard;
        return Object.assign({}, d, { width: d.width - 2 * Theme.boardPad, height: d.height - 2 * Theme.boardPad });
    }
    width: cfg.width
    height: cfg.height

    // Ids of tiles that are currently hidden. Only recomputed while the grid
    // is visible: Qt reports every child as invisible while the grid is, and
    // tiles would otherwise jump to their ifHidden geometry on every morph.
    property var hiddenIds: []
    function updateHidden() {
        if (!grid.visible) return;
        const ids = [];
        for (let i = 0; i < rep.count; i++) {
            const t = rep.itemAt(i);
            if (t && !t.shown) ids.push(t.tile.id);
        }
        if (JSON.stringify(ids) !== JSON.stringify(hiddenIds)) hiddenIds = ids;
    }
    onVisibleChanged: updateHidden()

    Repeater {
        id: rep
        model: grid.cfg.tiles
        onItemAdded: grid.updateHidden()

        Item {
            id: cell
            required property var modelData
            readonly property var tile: modelData
            readonly property bool shown: loader.shown
            onShownChanged: grid.updateHidden()

            readonly property var rect: Layout.tileRect(tile, grid.cfg, grid.hiddenIds)
            x: rect.x
            y: rect.y
            width: rect.width
            height: rect.height
            Behavior on x      { NumberAnimation { duration: Theme.anim } }
            Behavior on y      { NumberAnimation { duration: Theme.anim } }
            Behavior on width  { NumberAnimation { duration: Theme.anim } }
            Behavior on height { NumberAnimation { duration: Theme.anim } }

            SlotLoader {
                id: loader
                anchors.fill: parent
                ref: cell.tile.id
                kind: "tile"
                screen: grid.screen
                expanded: grid.expanded
            }
        }
    }
}
