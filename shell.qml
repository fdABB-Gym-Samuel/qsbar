// Entry point. Quickshell loads this file.
// One bar is created per connected monitor via Variants.
import Quickshell
import "modules"

ShellRoot {
    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }
}
