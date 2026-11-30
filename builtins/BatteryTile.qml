import Quickshell.Services.UPower
import QtQuick
import CatppuccinBar

// Battery tile (UPower); click for details. Hidden on machines without a battery.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    readonly property var bat: UPower.displayDevice
    readonly property bool present: bat && bat.isLaptopBattery
    readonly property int  pct: bat ? Math.round(bat.percentage * 100) : 0
    readonly property bool charging: bat && bat.state === UPowerDeviceState.Charging

    visible: present
    icon: Theme.batteryIcon(pct, charging)
    label: charging ? "Battery — charging" : "Battery"
    accent: charging ? Theme.green
        : pct <= 15 ? Theme.red : pct <= 30 ? Theme.peach : Theme.green
    value: pct + "%"
    fill: pct / 100
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    BatteryPopup { id: popup; anchorItem: root }
}
