pragma Singleton

import Quickshell
import QtQuick

// State shared by every instance of the pill and tile, on every monitor.
Singleton {
    property int count: 0
    onCountChanged: console.log("hello plugin: count " + count)
}
