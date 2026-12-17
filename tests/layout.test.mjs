import { test } from "node:test";
import assert from "node:assert/strict";
import { mergeConfig, resolveRef, cellSize, tileRect } from "../CatppuccinBar/layout.mjs";

const grid = { width: 380, height: 380, columns: 12, rows: 10, gap: 10 };
const B = {
  cpu: { bar: "/b/CpuItem.qml", tile: "/b/CpuTile.qml" },
  clock: { bar: "/b/ClockItem.qml", tile: "/b/ClockTile.qml" },
};
const anki = {
  id: "anki",
  barItems: { default: "/a.qml" },
  tiles: { streak: "/s.qml" },
  root: null,
  settings: { x: 1 },
};

test("mergeConfig fills missing keys", () => {
  const d = { bar: { left: [], center: ["clock"] } };
  assert.deepEqual(mergeConfig(d, { bar: { left: ["cpu"] } }), {
    bar: { left: ["cpu"], center: ["clock"] },
  });
  assert.equal(mergeConfig(d, null), d);
  assert.equal(mergeConfig(d, "garbage"), d);
});

test("mergeConfig: user arrays replace default arrays", () => {
  const d = { bar: { right: ["cpu", "memory"] } };
  assert.deepEqual(mergeConfig(d, { bar: { right: ["clock"] } }), { bar: { right: ["clock"] } });
});

test("resolveRef builtin", () => {
  assert.deepEqual(resolveRef("cpu", "bar", B, []), { url: B.cpu.bar, pluginId: "", settings: {} });
  assert.deepEqual(resolveRef("clock", "tile", B, []), { url: B.clock.tile, pluginId: "", settings: {} });
});

test("resolveRef plugin default and named", () => {
  assert.deepEqual(resolveRef("anki", "bar", B, [anki]), { url: "/a.qml", pluginId: "anki", settings: { x: 1 } });
  assert.deepEqual(resolveRef("anki/streak", "tile", B, [anki]), { url: "/s.qml", pluginId: "anki", settings: { x: 1 } });
});

test("resolveRef missing kind returns null", () => {
  assert.equal(resolveRef("anki", "tile", B, [anki]), null);
  assert.equal(resolveRef("nope", "bar", B, [anki]), null);
  assert.equal(resolveRef("anki/zzz", "bar", B, [anki]), null);
});

test("cellSize default", () => {
  const c = cellSize(grid);
  assert.equal(c.w, 22.5);
  assert.equal(c.h, 29);
});

test("tileRect basic", () => {
  assert.deepEqual(tileRect({ id: "bluetooth", col: 8, row: 0, w: 4, h: 4 }, grid, []), {
    x: 260, y: 0, width: 120, height: 146,
  });
});

const volume = { id: "volume", col: 0, row: 7, w: 6, h: 3, ifHidden: { tile: "battery", w: 12 } };

test("tileRect ifHidden applies", () => {
  const r = tileRect(volume, grid, ["battery"]);
  assert.equal(r.width, 380);
  assert.equal(r.x, 0);
  assert.equal(r.y, 7 * (29 + 10));
});

test("tileRect reverts when tile visible", () => {
  assert.equal(tileRect(volume, grid, []).width, 185);
});

test("mergeConfig keeps defaults for wrong-typed values and reports them", () => {
  const d = { bar: { right: ["cpu"] }, dashboard: { width: 380, tiles: [] }, plugins: [] };
  const warnings = [];
  const m = mergeConfig(d, { bar: { right: "cpu" }, dashboard: { width: 500, tiles: { id: "x" } }, plugins: {} }, warnings);
  assert.deepEqual(m, { bar: { right: ["cpu"] }, dashboard: { width: 500, tiles: [] }, plugins: [] });
  assert.deepEqual(warnings.sort(), ["bar.right", "dashboard.tiles", "plugins"]);
});

test("mergeConfig keeps default object when user gives a scalar", () => {
  const warnings = [];
  assert.deepEqual(mergeConfig({ bar: { left: [] } }, { bar: 5 }, warnings), { bar: { left: [] } });
  assert.deepEqual(warnings, ["bar"]);
});

import { panelLayout, dashboardOrigin } from "../CatppuccinBar/layout.mjs";

const col = { width: 400, height: 300, columns: 4, rows: 3, gap: 20 };

test("panelLayout: solo tiles are their own panels, gap between, none outside", () => {
  const L = panelLayout([{ id: "a", col: 0, row: 0, w: 2, h: 3 }, { id: "b", col: 2, row: 0, w: 2, h: 3 }], col, []);
  assert.equal(L.panels.length, 2);
  assert.deepEqual(L.panels[0], { id: "", members: [0], x: 0, y: 0, width: 190, height: 300 });
  assert.deepEqual(L.panels[1], { id: "", members: [1], x: 210, y: 0, width: 190, height: 300 });
});

test("panelLayout: tiles sharing a panel touch inside one frame", () => {
  const L = panelLayout([
    { id: "clock", col: 0, row: 0, w: 4, h: 1 },
    { id: "cpu", col: 0, row: 1, w: 4, h: 1, panel: "sys" },
    { id: "mem", col: 0, row: 2, w: 4, h: 1, panel: "sys" },
  ], col, []);
  assert.equal(L.panels.length, 2);
  const sys = L.panels[1];
  assert.deepEqual([sys.id, sys.members, sys.y, sys.height], ["sys", [1, 2], 107, 193]);
  assert.equal(L.tiles[1].y + L.tiles[1].height, L.tiles[2].y);      // no gap inside
  assert.deepEqual([L.tiles[1].top, L.tiles[2].top], [true, false]);
});

test("dashboardOrigin places by position and margin", () => {
  const d = { width: 400, height: 300, margin: 10 };
  assert.deepEqual(dashboardOrigin({ ...d, position: { horizontal: "left", vertical: "top" } }, 1000, 800), { x: 10, y: 10 });
  assert.deepEqual(dashboardOrigin({ ...d, position: { horizontal: "right", vertical: "bottom" } }, 1000, 800), { x: 590, y: 490 });
  assert.deepEqual(dashboardOrigin(d, 1000, 800), { x: 300, y: 250 });
});
