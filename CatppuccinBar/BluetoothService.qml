pragma Singleton

import Quickshell
import Quickshell.Bluetooth
import QtQuick

// Shared Bluetooth adapter state + controls (BlueZ via Quickshell's service), so
// the bar pill, the dashboard tile, and the bluetooth popup share one source.
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter ? adapter.enabled : false
    readonly property bool discovering: adapter ? adapter.discovering : false
    readonly property var deviceList: adapter ? adapter.devices.values : []

    // First connected device drives the summary label/icon.
    readonly property var connectedDevice: {
        for (const d of deviceList) if (d && d.connected) return d;
        return null;
    }
    readonly property int connectedCount: {
        let n = 0;
        for (const d of deviceList) if (d && d.connected) n++;
        return n;
    }

    function setEnabled(on) { if (adapter) adapter.enabled = on; }
    function setDiscovering(on) { if (adapter) adapter.discovering = on && enabled; }

    // Click a device: disconnect if connected, connect if paired, else pair.
    function activate(dev) {
        if (!dev) return;
        if (dev.state === BluetoothDeviceState.Connecting
            || dev.state === BluetoothDeviceState.Disconnecting) return;
        if (dev.connected) dev.disconnect();
        else if (dev.paired || dev.bonded) dev.connect();
        else dev.pair();
    }

    // Paired/connected devices first, then discovered ones; connected on top.
    function _sorted() {
        const rank = (d) => (d.connected ? 0 : (d.paired || d.bonded) ? 1 : 2);
        return deviceList.filter(d => d).slice().sort((a, b) =>
            rank(a) - rank(b)
            || (b.paired || b.bonded ? 1 : 0) - (a.paired || a.bonded ? 1 : 0)
            || (a.deviceName || a.name || "").localeCompare(b.deviceName || b.name || ""));
    }
    readonly property var sortedDevices: _sorted()
}
