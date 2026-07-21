import Quickshell
import Quickshell.Bluetooth
import QtQuick
import "../config"
import "../components"

// Bluetooth status from BlueZ (via Quickshell's native service); click for a
// device list. Toggle the adapter, scan, and connect/disconnect from the popup.
Pill {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool enabled: adapter ? adapter.enabled : false
    readonly property var deviceList: adapter ? adapter.devices.values : []

    // First connected device drives the pill label/icon.
    readonly property var connectedDevice: {
        for (const d of deviceList) if (d && d.connected) return d;
        return null;
    }
    readonly property int connectedCount: {
        let n = 0;
        for (const d of deviceList) if (d && d.connected) n++;
        return n;
    }

    // Hide entirely on machines with no Bluetooth adapter.
    visible: adapter !== null

    accent: !enabled ? Theme.overlay0 : connectedDevice ? Theme.blue : Theme.subtext0
    iconSize: Theme.iconSizeSmall
    icon: !enabled ? Theme.icons.bluetoothOff
        : connectedDevice ? Theme.icons.bluetoothOn
        :                    Theme.icons.bluetooth
    label: !enabled ? "Off"
         : connectedDevice ? (connectedCount > 1 ? connectedCount + " devices"
                                                  : connectedDevice.deviceName || connectedDevice.name || "Connected")
         : "On"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    // Scan for nearby devices only while the popup is open and the radio is on.
    function _updateDiscovery() {
        if (adapter) adapter.discovering = popup.isOpen && enabled;
    }
    onEnabledChanged: _updateDiscovery()
    Connections {
        target: popup
        function onIsOpenChanged() { root._updateDiscovery(); }
    }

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

    DetailPopup {
        id: popup
        anchorItem: root
        contentWidth: 300
        title: "Bluetooth"
        headerIcon: root.connectedDevice ? Theme.icons.bluetoothOn
                  : root.enabled ? Theme.icons.bluetooth
                  :                Theme.icons.bluetoothOff
        headerColor: root.enabled ? Theme.blue : Theme.overlay0

        Column {
            width: parent.width
            spacing: 9

            // Adapter toggle + scan control.
            Item {
                width: parent.width
                height: 26
                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Bluetooth"
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: true
                }
                // Scanning spinner (shows while discovering).
                Spinner {
                    id: scanSpinner
                    anchors.right: sw.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    size: 15
                    color: Theme.blue
                    visible: root.adapter ? root.adapter.discovering : false
                    running: visible
                }
                Rectangle {
                    id: sw
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 40; height: 22; radius: 11
                    color: root.enabled ? Theme.blue : Theme.surface2
                    Behavior on color { ColorAnimation { duration: Theme.anim } }
                    Rectangle {
                        width: 16; height: 16; radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.enabled ? parent.width - width - 3 : 3
                        color: Theme.crust
                        Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (root.adapter) root.adapter.enabled = !root.enabled
                    }
                }
            }

            // Radio-off hint.
            Text {
                width: parent.width
                visible: !root.enabled
                text: "Bluetooth is off."
                color: Theme.subtext0
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
            }

            // Scanning / empty state.
            Row {
                width: parent.width
                spacing: 8
                visible: root.enabled && root.sortedDevices.length === 0
                Spinner {
                    size: 15
                    color: Theme.subtext0
                    visible: root.adapter ? root.adapter.discovering : false
                    running: visible
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: (root.adapter && root.adapter.discovering) ? "Scanning…" : "No devices found"
                    color: Theme.subtext0
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Device list.
            ListView {
                id: list
                width: parent.width
                height: Math.min(contentHeight, 216)
                visible: root.enabled && root.sortedDevices.length > 0
                clip: true
                spacing: 1
                model: root.sortedDevices
                boundsBehavior: Flickable.StopAtBounds

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool busy: modelData.state === BluetoothDeviceState.Connecting
                                              || modelData.state === BluetoothDeviceState.Disconnecting
                                              || modelData.pairing
                    width: ListView.view.width
                    height: 34
                    radius: 8
                    color: rowMa.containsMouse ? Theme.surface1 : "transparent"

                    Text {
                        id: devIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: Theme.bluetoothDeviceIcon(modelData.icon)
                        color: modelData.connected ? Theme.blue
                             : (modelData.paired || modelData.bonded) ? Theme.text : Theme.overlay0
                        font.family: Theme.font
                        font.pixelSize: Theme.iconSize - 3
                    }
                    Text {
                        anchors.left: devIcon.right
                        anchors.leftMargin: 9
                        anchors.right: badges.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.deviceName || modelData.name || modelData.address
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        font.bold: modelData.connected
                        elide: Text.ElideRight
                    }
                    Row {
                        id: badges
                        anchors.right: parent.right
                        anchors.rightMargin: 9
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 6
                        // Battery level, when the device reports it.
                        Text {
                            visible: modelData.batteryAvailable && !busy
                            text: {
                                const b = modelData.battery;
                                return (b <= 1 ? Math.round(b * 100) : Math.round(b)) + "%";
                            }
                            color: Theme.subtext0
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Spinner {
                            visible: busy
                            running: busy
                            size: 14
                            color: Theme.blue
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            visible: modelData.connected && !busy
                            text: Theme.icons.check
                            color: Theme.blue
                            font.family: Theme.font
                            font.pixelSize: Theme.iconSize - 2
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                    MouseArea {
                        id: rowMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.activate(modelData)
                    }
                }
            }
        }
    }
}
