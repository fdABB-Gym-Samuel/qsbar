import QtQuick
import CatppuccinBar

// Bluetooth: the icon alone, or the connected device in flaps; click for the
// device list. Hidden with no adapter.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    visible: BluetoothService.available
    icon: !BluetoothService.enabled ? Theme.icons.bluetoothOff
        : BluetoothService.connectedDevice ? Theme.icons.bluetoothOn : Theme.icons.bluetooth
    label: BluetoothService.connectedDevice
        ? (BluetoothService.connectedCount > 1 ? BluetoothService.connectedCount + " dev"
           : BluetoothService.connectedDevice.deviceName || BluetoothService.connectedDevice.name || "on")
        : ""
    maxCells: 6                            // device names are long; the popup has them whole
    tone: BluetoothService.enabled ? "normal" : "off"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    BluetoothPopup { id: popup; anchorItem: root }
}
