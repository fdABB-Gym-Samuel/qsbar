import QtQuick
import CatppuccinBar

// Bluetooth status tile; click for the device list. Hidden with no adapter.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    visible: BluetoothService.available
    icon: !BluetoothService.enabled ? Theme.icons.bluetoothOff
        : BluetoothService.connectedDevice ? Theme.icons.bluetoothOn
        :                                     Theme.icons.bluetooth
    label: "Bluetooth"
    accent: !BluetoothService.enabled ? Theme.overlay0
        : BluetoothService.connectedDevice ? Theme.blue : Theme.subtext0
    value: !BluetoothService.enabled ? "Off"
         : BluetoothService.connectedDevice
             ? (BluetoothService.connectedCount > 1 ? BluetoothService.connectedCount + " devices"
                : BluetoothService.connectedDevice.deviceName || BluetoothService.connectedDevice.name || "Connected")
         : "On"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    BluetoothPopup { id: popup; anchorItem: root }
}
