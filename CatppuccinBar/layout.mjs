// Pure layout logic shared by the bar's QML (`import "layout.mjs" as Layout`)
// and tested with node (tests/layout.test.mjs). No imports, no Qt APIs.

function isObject(v) {
    return v !== null && typeof v === "object" && !Array.isArray(v);
}

// Deep-merge `user` over `defaults`. Arrays in `user` replace arrays in
// `defaults`. A missing or non-object `user` returns `defaults` unchanged.
// Where the default is an array or object and the user value isn't the same
// kind, the default is kept and the key's dotted path is pushed to `warnings`.
export function mergeConfig(defaults, user, warnings, prefix) {
    if (!isObject(user)) return defaults;
    const out = Object.assign({}, defaults);
    for (const key of Object.keys(user)) {
        const path = prefix ? prefix + "." + key : key;
        const d = defaults[key];
        const u = user[key];
        if (isObject(d)) {
            if (isObject(u)) out[key] = mergeConfig(d, u, warnings, path);
            else if (warnings) warnings.push(path);
        } else if (Array.isArray(d) && !Array.isArray(u)) {
            if (warnings) warnings.push(path);
        } else {
            out[key] = u;
        }
    }
    return out;
}

// Resolve a reference ("cpu", "anki", "anki/streak") to the QML file that
// implements it as a bar item ("bar") or dashboard tile ("tile").
// Returns { url, pluginId, settings } or null if nothing provides it.
export function resolveRef(ref, kind, builtins, plugins) {
    const slash = ref.indexOf("/");
    const id = slash < 0 ? ref : ref.slice(0, slash);
    const name = slash < 0 ? "default" : ref.slice(slash + 1);

    if (slash < 0 && builtins && Object.prototype.hasOwnProperty.call(builtins, id)) {
        const url = builtins[id][kind];
        return url ? { url, pluginId: "", settings: {} } : null;
    }
    const plugin = (plugins || []).find(p => p.id === id);
    if (!plugin) return null;
    const table = kind === "bar" ? plugin.barItems : plugin.tiles;
    const url = table ? table[name] : undefined;
    return url ? { url, pluginId: plugin.id, settings: plugin.settings || {} } : null;
}

// Size of one grid cell, from the dashboard's pixel size, grid and gap.
export function cellSize(grid) {
    return {
        w: (grid.width - (grid.columns - 1) * grid.gap) / grid.columns,
        h: (grid.height - (grid.rows - 1) * grid.gap) / grid.rows,
    };
}

// Pixel rectangle of a tile. While `tile.ifHidden.tile` is among `hiddenIds`
// the ifHidden geometry applies (omitted fields keep the tile's own values).
export function tileRect(tile, grid, hiddenIds) {
    let g = tile;
    const alt = tile.ifHidden;
    if (alt && (hiddenIds || []).indexOf(alt.tile) >= 0) {
        g = {
            col: alt.col ?? tile.col,
            row: alt.row ?? tile.row,
            w: alt.w ?? tile.w,
            h: alt.h ?? tile.h,
        };
    }
    const c = cellSize(grid);
    return {
        x: g.col * (c.w + grid.gap),
        y: g.row * (c.h + grid.gap),
        width: g.w * c.w + (g.w - 1) * grid.gap,
        height: g.h * c.h + (g.h - 1) * grid.gap,
    };
}

// The geometry a tile has now: its ifHidden geometry while that tile is hidden.
export function effectiveGeometry(tile, hiddenIds) {
    const alt = tile.ifHidden;
    if (!alt || (hiddenIds || []).indexOf(alt.tile) < 0) return tile;
    return { col: alt.col ?? tile.col, row: alt.row ?? tile.row, w: alt.w ?? tile.w, h: alt.h ?? tile.h };
}

// Panels: every tile sits in a framed panel. Tiles naming the same `panel`
// share one frame (the bounding box of their cells) and touch inside it; a
// tile without one gets its own. `grid.gap` is the space between panels, and
// the outer edge of the dashboard has none. Returns
//   { tiles: [{ x, y, width, height, top, left }],  // by tile index; top/left:
//                                                   // on the panel's top/left edge
//     panels: [{ id, x, y, width, height, members: [tile index] }] }
export function panelLayout(tiles, grid, hiddenIds) {
    const g = grid.gap;
    // Cells over a grid widened by one gap, shifted by half a gap: insetting
    // every panel by half a gap then leaves exactly the configured size.
    const cw = (grid.width + g) / grid.columns;
    const ch = (grid.height + g) / grid.rows;
    const cell = (t) => {
        const e = effectiveGeometry(t, hiddenIds);
        return { x0: e.col * cw - g / 2, y0: e.row * ch - g / 2, x1: (e.col + e.w) * cw - g / 2, y1: (e.row + e.h) * ch - g / 2 };
    };
    const groups = [];
    const byName = {};
    tiles.forEach((t, i) => {
        const name = t.panel;
        if (name === undefined || name === null || name === "") { groups.push({ id: "", members: [i] }); return; }
        if (!(name in byName)) { byName[name] = groups.length; groups.push({ id: name, members: [] }); }
        groups[byName[name]].members.push(i);
    });
    const outTiles = new Array(tiles.length);
    const panels = groups.map((p) => {
        const cs = p.members.map((i) => cell(tiles[i]));
        const b = {
            x0: Math.min(...cs.map((c) => c.x0)) + g / 2, y0: Math.min(...cs.map((c) => c.y0)) + g / 2,
            x1: Math.max(...cs.map((c) => c.x1)) - g / 2, y1: Math.max(...cs.map((c) => c.y1)) - g / 2,
        };
        p.members.forEach((i, k) => {
            const c = cs[k];
            const x0 = Math.max(c.x0, b.x0), y0 = Math.max(c.y0, b.y0);
            outTiles[i] = {
                x: Math.round(x0), y: Math.round(y0),
                width: Math.round(Math.min(c.x1, b.x1)) - Math.round(x0),
                height: Math.round(Math.min(c.y1, b.y1)) - Math.round(y0),
                top: c.y0 <= b.y0 + 0.5, left: c.x0 <= b.x0 + 0.5,
            };
        });
        return { id: p.id, members: p.members, x: Math.round(b.x0), y: Math.round(b.y0),
                 width: Math.round(b.x1) - Math.round(b.x0), height: Math.round(b.y1) - Math.round(b.y0) };
    });
    return { tiles: outTiles, panels };
}

// Where the dashboard sits on a screen of `sw` x `sh`:
// position { horizontal: left|center|right, vertical: top|center|bottom }.
export function dashboardOrigin(dash, sw, sh) {
    const p = dash.position || {};
    const m = dash.margin ?? 0;
    const h = p.horizontal || "center", v = p.vertical || "center";
    return {
        x: Math.round(h === "left" ? m : h === "right" ? sw - dash.width - m : (sw - dash.width) / 2),
        y: Math.round(v === "top" ? m : v === "bottom" ? sh - dash.height - m : (sh - dash.height) / 2),
    };
}
