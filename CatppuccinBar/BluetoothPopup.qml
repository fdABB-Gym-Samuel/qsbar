import Quickshell
import Quickshell.Bluetooth
import QtQuick

// Bluetooth detail popup: adapter toggle, scan, and a device list you can
// connect/disconnect/pair. Reads/controls the shared BluetoothService.
DetailPopup {
    id: popup
    contentWidth: 300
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
            Text {
                text: BluetoothService.discovering ? "Scanning…" : "No devices found"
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
            visible: BluetoothService.enabled && BluetoothService.sortedDevices.length > 0
            clip: true
            spacing: 1
            model: BluetoothService.sortedDevices
            boundsBehavior: Flickable.StopAtBounds

            delegate: Rectangle {
                required property var modelData
                readonly property bool busy: modelData.state === BluetoothDeviceState.Connecting
                                          || modelData.state === BluetoothDeviceState.Disconnecting
                                          || modelData.pairing
                width: ListView.view.width
                height: 34
                radius: Theme.cellRadius
                color: rowMa.containsMouse ? Theme.rule : "transparent"

                Text {
                    id: devIcon
                    anchors.left: parent.left
                    anchors.leftMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: Theme.lettertoothDeviceIcon(modelData.icon)
                    color: modelData.connected ? Theme.letter
                         : (modelData.paired || modelData.bonded) ? Theme.letter : Theme.overlay0
                    font.family: Theme.iconFont
                    font.pixelSize: Theme.iconSize - 3
                }
                Text {
                    anchors.left: devIcon.right
                    anchors.leftMargin: 9
                    anchors.right: badges.left
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData.deviceName || modelData.name || modelData.address
                    color: Theme.letter
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    font.weight: modelData.connected ? Font.DemiBold : Font.Normal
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
                        color: Theme.letter
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        visible: modelData.connected && !busy
                        text: Theme.icons.check
                        color: Theme.letter
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.iconSize - 2
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea {
                    id: rowMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: BluetoothService.activate(modelData)
                }
            }
        }
    }
}
