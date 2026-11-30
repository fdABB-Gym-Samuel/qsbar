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
