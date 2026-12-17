import QtQuick
import CatppuccinBar

// Bluetooth as a board row; click for the device list. Without an adapter the
// row stays, printed grey.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: !BluetoothService.enabled ? Theme.icons.bluetoothOff
        : BluetoothService.connectedDevice ? Theme.icons.bluetoothOn : Theme.icons.bluetooth
    label: "Bluetooth"
    value: !BluetoothService.available ? "—" : !BluetoothService.enabled ? "off"
         : BluetoothService.connectedDevice
             ? (BluetoothService.connectedCount > 1 ? BluetoothService.connectedCount + " devices"
                : BluetoothService.connectedDevice.deviceName || BluetoothService.connectedDevice.name || "connected")
         : "on"
    cells: 0
    tone: BluetoothService.available && BluetoothService.enabled ? "normal" : "off"
    status: !BluetoothService.available ? "no adapter" : !BluetoothService.enabled ? "radio off"
          : BluetoothService.connectedDevice ? "connected" : "no device"
    active: popup.isOpen
    interactive: BluetoothService.available
    onClicked: PopupManager.toggle(popup)
    BluetoothPopup { id: popup; anchorItem: root }
}
