import QtQuick
import CatppuccinBar

// Loads one bar item or dashboard tile by reference ("cpu", "anki",
// "anki/streak") and hands it the item/tile contract properties:
// settings and pluginId once, screen and expanded as live bindings.
// Components declare the ones they use as plain (non-required) properties.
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

    Component.onCompleted: {
        if (!resolved) {
            console.warn("catppuccin-bar: nothing provides \"" + ref + "\" as a "
                + (kind === "bar" ? "bar item" : "dashboard tile") + "; skipping it");
            return;
        }
        // settings/pluginId as initial properties, so they are set before the
        // component's Component.onCompleted runs.
        setSource(resolved.url, { settings: resolved.settings, pluginId: resolved.pluginId });
    }

    onLoaded: {
        if ("screen" in item) item.screen = Qt.binding(() => slot.screen);
        if ("expanded" in item) item.expanded = Qt.binding(() => slot.expanded);
    }

    onStatusChanged: {
        if (status === Loader.Error)
            console.error("catppuccin-bar: failed to load " + ref + " from " + resolved.url);
    }
}
