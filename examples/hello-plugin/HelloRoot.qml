import Quickshell
import Quickshell.Io
import QtQuick

// Created once per shell (not per monitor): the place for windows, IPC
// handlers and background work. Try: qs ipc call hello bump
Scope {
    property var settings: ({})
    property string pluginId: ""

    IpcHandler {
        target: "hello"
        function bump(): void { HelloState.count++; }
    }
}
