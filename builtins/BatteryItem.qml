import Quickshell.Services.UPower
import QtQuick
import CatppuccinBar

// Battery charge in flap cells; click for details. Hidden without a battery.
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
    readonly property string level: charging ? "normal" : pct <= 15 ? "alarm" : pct <= 30 ? "attention" : "normal"

    visible: present
    icon: Theme.batteryIcon(pct, charging)
    label: String(pct)
    cells: 3
    tone: level
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    BatteryPopup { id: popup; anchorItem: root }
}
