pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick

// Tracks which special workspace (scratchpad) is currently *shown* on each
// monitor. Quickshell 0.3.0 does not parse Hyprland's `activespecial` events, so
// a monitor's `lastIpcObject.specialWorkspace` goes stale the moment a scratchpad
// is toggled. We instead listen to the raw event stream — which passes every
// event through, handled or not — and keep our own map.
//
//   activespecialv2 >> WORKSPACEID,WORKSPACENAME,MONITORNAME
//   activespecial   >> WORKSPACENAME,MONITORNAME
//
// An empty workspace name means the special workspace was hidden on that monitor.
Singleton {
    id: root

    // monitor name -> shown special workspace name (absent when none is shown)
    property var byMonitor: ({})

    // Special workspace currently visible on the given monitor ("" = none).
    function shownFor(monitorName) {
        return (monitorName && root.byMonitor[monitorName]) || "";
    }

    function _set(monitor, ws) {
        if (!monitor)
            return;
        const m = Object.assign({}, root.byMonitor);
        if (ws && ws.length > 0)
            m[monitor] = ws;
        else
            delete m[monitor];
        root.byMonitor = m;   // reassign wholesale so bindings re-evaluate
    }

    // Seed from the initial (accurate at startup) monitor snapshot, so a
    // scratchpad already open when the shell launches is accounted for.
    Component.onCompleted: {
        const mons = Hyprland.monitors ? Hyprland.monitors.values : [];
        const m = {};
        for (let i = 0; i < mons.length; i++) {
            const mo = mons[i];
            const sw = mo && mo.lastIpcObject ? mo.lastIpcObject.specialWorkspace : null;
            if (sw && sw.name)
                m[mo.name] = sw.name;
        }
        root.byMonitor = m;
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event.name;
            if (n !== "activespecial" && n !== "activespecialv2")
                return;
            // The monitor name is always the last comma-separated field; the
            // workspace name is what's between (v2 has a leading id we drop).
            const parts = event.data.split(",");
            if (parts.length < 2)
                return;
            const monitor = parts[parts.length - 1];
            const ws = (n === "activespecialv2" ? parts.slice(1, -1) : parts.slice(0, -1)).join(",");
            root._set(monitor, ws);
        }
    }
}
