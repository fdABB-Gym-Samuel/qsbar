import Quickshell.Services.UPower
import QtQuick
import CatppuccinBar

// Battery level from UPower; click for details. Hidden on machines without a battery.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    readonly property var bat: UPower.displayDevice
    readonly property bool present: bat && bat.isLaptopBattery
    readonly property int pct: bat ? Math.round(bat.percentage * 100) : 0   // percentage is 0.0–1.0
    readonly property bool charging: bat && bat.state === UPowerDeviceState.Charging
    readonly property color levelColor: charging ? Theme.green
        : pct <= 15 ? Theme.red : pct <= 30 ? Theme.peach : Theme.green

    visible: present
    accent: levelColor
    label: pct + "%"
    icon: Theme.batteryIcon(pct, charging)
    iconSize: Theme.iconSizeBattery
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    BatteryPopup { id: popup; anchorItem: root }
}
