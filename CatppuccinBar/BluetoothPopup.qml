import Quickshell
import Quickshell.Bluetooth
import QtQuick

// Bluetooth detail popup: adapter toggle, scan, and a device list you can
// connect/disconnect/pair. Reads/controls the shared BluetoothService.
DetailPopup {
    id: popup
    contentWidth: 360
    title: "Bluetooth"
    headerIcon: BluetoothService.connectedDevice ? Theme.icons.bluetoothOn
              : BluetoothService.enabled ? Theme.icons.bluetooth
              :                            Theme.icons.bluetoothOff
    headerColor: BluetoothService.enabled ? Theme.letter : Theme.overlay0

    // Scan for nearby devices only while THIS popup is open and the radio is on.
    // Guard on isOpen so the other (closed) instance never fights this one.
    onIsOpenChanged: BluetoothService.setDiscovering(isOpen)
    Connections {
        target: BluetoothService
        function onEnabledChanged() { if (popup.isOpen) BluetoothService.setDiscovering(true); }
    }

    Column {
        width: parent.width
        spacing: 9

        // Adapter toggle + scan control.
        Item {
            width: parent.width
            height: 26
            Caption {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Bluetooth"
                color: Theme.letter
                font.pixelSize: Theme.fontSizeSmall
            }
            // Scanning spinner (shows while discovering).
            Spinner {
                anchors.right: sw.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                color: Theme.letter
                visible: BluetoothService.discovering
                running: visible
            }
            BoardSwitch {
                id: sw
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: BluetoothService.enabled
                available: BluetoothService.available
                onToggled: BluetoothService.setEnabled(!BluetoothService.enabled)
            }
        }

        // Radio-off hint.
        Caption {
            width: parent.width
            visible: !BluetoothService.available || !BluetoothService.enabled
            text: !BluetoothService.available ? "No Bluetooth adapter found" : "The radio is off"
            wrapMode: Text.WordWrap
        }

        // Scanning / empty state.
        Row {
            width: parent.width
            spacing: 8
            visible: BluetoothService.enabled && BluetoothService.sortedDevices.length === 0
            Spinner {
                size: 15
                color: Theme.subtext0
                visible: BluetoothService.discovering
                running: visible
                anchors.verticalCenter: parent.verticalCenter
            }
            Caption {
                text: BluetoothService.discovering ? "Scanning…" : "No devices found"
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        // Device list.
        ListView {
            id: list
            width: parent.width
            height: Math.min(contentHeight, 264)
            visible: BluetoothService.enabled && BluetoothService.sortedDevices.length > 0
            clip: true
            spacing: 0
            model: BluetoothService.sortedDevices
            boundsBehavior: Flickable.StopAtBounds

            delegate: ListRow {
                required property var modelData
                required property int index
                readonly property bool busy: modelData.state === BluetoothDeviceState.Connecting
                                          || modelData.state === BluetoothDeviceState.Disconnecting
                                          || modelData.pairing
                width: ListView.view.width
                first: index === 0
                current: modelData.connected
                icon: Theme.bluetoothDeviceIcon(modelData.icon)
                iconColor: modelData.connected ? Theme.letter
                         : (modelData.paired || modelData.bonded) ? Theme.subtext0 : Theme.offInk
                text: modelData.deviceName || modelData.name || modelData.address
                onClicked: BluetoothService.activate(modelData)

                Caption {
                    visible: modelData.batteryAvailable && !parent.parent.busy
                    anchors.verticalCenter: parent.verticalCenter
                    text: {
                        const b = modelData.battery;
                        return (b <= 1 ? Math.round(b * 100) : Math.round(b)) + "%";
                    }
                }
                Spinner {
                    visible: parent.parent.busy
                    running: visible
                    size: 15
                    color: Theme.letter
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
}
