// Entry point. Quickshell loads this file.
// One bar is created per connected monitor via Variants; each plugin's root
// object (if it has one) is created once for the whole shell.
import Quickshell
import Quickshell.Io
import QtQuick
import CatppuccinBar
import "modules"

ShellRoot {
    id: shellRoot

    // `catppuccin-bar ipc call bar reload`: re-read the config (layout, theme, plugins).
    IpcHandler {
        target: "bar"
        function reload(): void { Config.reload(); }
    }

    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }

    Instantiator {
        model: Config.plugins.filter(p => p.root)

        delegate: QtObject {
            required property var modelData
            property var instance: null

            Component.onCompleted: {
                const p = modelData;
                const url = p.root.startsWith("/") ? "file://" + p.root : p.root;
                const component = Qt.createComponent(url);
                if (component.status !== Component.Ready) {
                    console.error("catppuccin-bar: failed to load " + p.id + " root from " + url
                        + ": " + component.errorString());
                    return;
                }
                // Initial properties: set before the root's Component.onCompleted.
                instance = component.createObject(shellRoot, { settings: p.settings, pluginId: p.id });
                if (!instance) {
                    console.error("catppuccin-bar: failed to create " + p.id + " root");
                    return;
                }
            }
            Component.onDestruction: if (instance) instance.destroy()
        }
    }
}
