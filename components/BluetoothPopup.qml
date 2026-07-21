import Quickshell
import Quickshell.Bluetooth
import QtQuick
import "../config"

// Bluetooth detail popup: adapter toggle, scan, and a device list you can
// connect/disconnect/pair. Reads/controls the shared BluetoothService.
DetailPopup {
    id: popup
    contentWidth: 300
    title: "Bluetooth"
    headerIcon: BluetoothService.connectedDevice ? Theme.icons.bluetoothOn
              : BluetoothService.enabled ? Theme.icons.bluetooth
              :                            Theme.icons.bluetoothOff
    headerColor: BluetoothService.enabled ? Theme.blue : Theme.overlay0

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
                anchors.right: sw.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                color: Theme.blue
                visible: BluetoothService.discovering
                running: visible
            }
            Rectangle {
                id: sw
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 40; height: 22; radius: 11
                color: BluetoothService.enabled ? Theme.blue : Theme.surface2
                Behavior on color { ColorAnimation { duration: Theme.anim } }
                Rectangle {
                    width: 16; height: 16; radius: 8
                    anchors.verticalCenter: parent.verticalCenter
                    x: BluetoothService.enabled ? parent.width - width - 3 : 3
                    color: Theme.crust
                    Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: BluetoothService.setEnabled(!BluetoothService.enabled)
                }
            }
        }

        // Radio-off hint.
        Text {
            width: parent.width
            visible: !BluetoothService.enabled
            text: "Bluetooth is off."
            color: Theme.subtext0
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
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
                    onClicked: BluetoothService.activate(modelData)
                }
            }
        }
    }
}
