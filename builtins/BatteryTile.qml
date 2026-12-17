import Quickshell.Services.UPower
import QtQuick
import CatppuccinBar

// Battery as a board row; click for details. On mains-only machines the row
// stays, printed grey.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    readonly property var bat: UPower.displayDevice
    readonly property bool present: bat && bat.isLaptopBattery
    readonly property int pct: bat ? Math.round(bat.percentage * 100) : 0   // percentage is 0.0–1.0
    readonly property bool charging: bat && bat.state === UPowerDeviceState.Charging
    readonly property string level: charging ? "normal" : pct <= 15 ? "alarm" : pct <= 30 ? "attention" : "normal"

    icon: present ? Theme.batteryIcon(pct, charging) : Theme.icons.flash
    label: "Battery"
    value: present ? pct + "%" : "ac"
    tone: present ? level : "off"
    status: !present ? "no battery" : charging ? "charging"
          : bat.state === UPowerDeviceState.FullyCharged ? "full" : level === "alarm" ? "low" : "on battery"
    fill: present ? pct / 100 : -1
    active: popup.isOpen
    interactive: present
    onClicked: PopupManager.toggle(popup)
    BatteryPopup { id: popup; anchorItem: root }
}
