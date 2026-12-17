import QtQuick
import CatppuccinBar
import "../CatppuccinBar/layout.mjs" as Layout

// The dashboard: configured tiles on a grid (Config.dashboard: width, height,
// columns, rows, gap, tiles[]), each inside a framed panel. Tiles naming the
// same `panel` share one frame and touch; `gap` is the space between panels.
// A tile with `ifHidden` takes other geometry while the named tile is hidden.
Item {
    id: grid

    property var screen: null
    property bool expanded: false

    readonly property var cfg: Config.dashboard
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

    readonly property var layout: Layout.panelLayout(cfg.tiles, cfg, hiddenIds)

    // Panel frames, behind the tiles. A panel whose tiles are all hidden goes too.
    Repeater {
        model: grid.layout.panels
        Rectangle {
            required property var modelData
            x: modelData.x
            y: modelData.y
            width: modelData.width
            height: modelData.height
            visible: modelData.members.some(i => grid.hiddenIds.indexOf(grid.cfg.tiles[i].id) < 0)
            radius: Theme.tileRadius
            color: Qt.rgba(Theme.board.r, Theme.board.g, Theme.board.b, Theme.tileOpacity)
            border.width: 1
            border.color: Theme.rule
            Behavior on x      { NumberAnimation { duration: Theme.anim } }
            Behavior on y      { NumberAnimation { duration: Theme.anim } }
            Behavior on width  { NumberAnimation { duration: Theme.anim } }
            Behavior on height { NumberAnimation { duration: Theme.anim } }
        }
    }

    Repeater {
        id: rep
        model: grid.cfg.tiles
        onItemAdded: grid.updateHidden()

        Item {
            id: cell
            required property var modelData
            required property int index
            readonly property var tile: modelData
            readonly property bool shown: loader.shown
            onShownChanged: grid.updateHidden()

            readonly property var rect: grid.layout.tiles[index]
            // Read by Tile: rules only between tiles inside one panel.
            readonly property bool atPanelTop: rect.top
            readonly property bool atPanelLeft: rect.left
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
