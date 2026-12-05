pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "layout.mjs" as Layout

// The bar's layout and plugins:
//   1. $CATPPUCCIN_BAR_CONFIG (written by the home-manager module), else
//   2. dev-config.json next to shell.qml (development; gitignored, watched
//      so edits apply live), else
//   3. nothing — defaults.json alone.
// Whatever the file leaves out comes from defaults.json.
Singleton {
    id: root

    readonly property string configPath: Quickshell.env("CATPPUCCIN_BAR_CONFIG") ?? ""

    readonly property var defaults: _parse(defaultsFile, true) ?? ({})
    readonly property var user: _parse(userFile, configPath !== "")
    readonly property var merged: {
        const warnings = [];
        const m = Layout.mergeConfig(defaults, user, warnings);
        if (warnings.length > 0)
            console.warn("catppuccin-bar: config has the wrong type at " + warnings.join(", ") + "; using defaults there");
        return m;
    }

    readonly property var bar: merged.bar
    readonly property var dashboard: merged.dashboard
    readonly property var plugins: merged.plugins ?? []
    readonly property var theme: merged.theme ?? ({ colors: ({}), font: "" })

    // Re-read the config file now (`catppuccin-bar ipc call bar reload`; home-manager
    // calls it after a switch, in case the file watch missed the file being replaced).
    function reload() { userFile.reload(); }

    // Built-in name -> { bar: url, tile: url }, made absolute.
    readonly property var builtins: {
        const table = _parse(builtinsFile, true) ?? {};
        const out = {};
        for (const name in table) {
            out[name] = {};
            for (const kind in table[name])
                out[name][kind] = _url(Quickshell.shellPath(table[name][kind]));
        }
        return out;
    }

    // Resolve "cpu" / "anki" / "anki/streak" as a bar item ("bar") or
    // dashboard tile ("tile"): { url, pluginId, settings } or null.
    function resolve(ref, kind) {
        const r = Layout.resolveRef(ref, kind, builtins, plugins);
        if (r) r.url = _url(r.url);
        return r;
    }

    function _url(path) {
        return path.startsWith("/") ? "file://" + path : path;
    }

    // Parse a FileView's JSON. Missing/invalid -> null (missing is logged
    // when `required`; parse errors always are).
    function _parse(file, required) {
        const text = file.text() ?? "";
        if (text.trim() === "") {
            if (required)
                console.error("catppuccin-bar: config " + file.path + " is missing or empty; using defaults");
            return null;
        }
        try {
            return JSON.parse(text);
        } catch (e) {
            console.error("catppuccin-bar: cannot parse config " + file.path + " (JSON " + e + "); using defaults");
            return null;
        }
    }

    FileView {
        id: defaultsFile
        path: Quickshell.shellPath("defaults.json")
        blockLoading: true
    }
    FileView {
        id: builtinsFile
        path: Quickshell.shellPath("builtins.json")
        blockLoading: true
    }
    FileView {
        id: userFile
        path: root.configPath !== "" ? root.configPath : Quickshell.shellPath("dev-config.json")
        blockLoading: true
        printErrors: root.configPath !== ""
        watchChanges: true   // edits (and home-manager switches) apply live
        onFileChanged: reload()
    }
}
