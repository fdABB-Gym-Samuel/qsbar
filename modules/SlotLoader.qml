import QtQuick
import CatppuccinBar

// Loads one bar item or dashboard tile by reference ("cpu", "anki",
// "anki/streak") and hands it the item/tile contract properties:
// settings and pluginId at creation (so they may be `required`), screen and
// expanded as live bindings right after. Follows the config: when the
// reference resolves to another file it reloads, and new settings are
// pushed to the live item (dev-config.json hot reload).
Loader {
    id: slot

    property string ref: ""
    property string kind: "bar"      // "bar" | "tile"
    property var screen: null
    property bool expanded: false

    // True when the item loaded and wants to be seen. Only meaningful while
    // the slot's ancestors are visible (Qt reports effective visibility).
    readonly property bool shown: status === Loader.Ready && item !== null && item.visible

    readonly property var resolved: Config.resolve(ref, kind)
    property string _loadedUrl: ""
    property string _loadedSettings: ""

    onResolvedChanged: _sync()
    Component.onCompleted: _sync()

    function _sync() {
        const r = resolved;
        if (!r) {
            if (_loadedUrl !== "") {
                _loadedUrl = "";
                source = "";
            }
            // The config may still be settling (e.g. the bar list updated
            // before the plugin list): only warn if it's still missing later.
            Qt.callLater(_warnIfMissing);
            return;
        }
        const settings = JSON.stringify(r.settings);
        if (r.url === _loadedUrl) {
            if (settings !== _loadedSettings) {
                _loadedSettings = settings;
                if (item && "settings" in item) item.settings = r.settings;
            }
            return;
        }
        _loadedUrl = r.url;
        _loadedSettings = settings;
        setSource(r.url, { settings: r.settings, pluginId: r.pluginId });
    }

    function _warnIfMissing() {
        if (!resolved)
            console.warn("catppuccin-bar: nothing provides \"" + ref + "\" as a "
                + (kind === "bar" ? "bar item" : "dashboard tile") + "; skipping it");
    }

    onLoaded: {
        if ("screen" in item) item.screen = Qt.binding(() => slot.screen);
        if ("expanded" in item) item.expanded = Qt.binding(() => slot.expanded);
    }

    onStatusChanged: {
        if (status === Loader.Error)
            console.error("catppuccin-bar: failed to load " + ref + " from " + _loadedUrl);
    }
}
