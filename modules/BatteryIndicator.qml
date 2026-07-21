import Quickshell.Services.UPower
import QtQuick
import "../config"
import "../components"

// Battery level from UPower; click for details. Hidden on machines without a battery.
Pill {
    id: root

    readonly property var bat: UPower.displayDevice
    readonly property bool present: bat && bat.isLaptopBattery
    readonly property int pct: bat ? Math.round(bat.percentage * 100) : 0   // percentage is 0.0–1.0
    readonly property bool charging: bat && bat.state === UPowerDeviceState.Charging
    readonly property color levelColor: charging ? Theme.green
        : pct <= 15 ? Theme.red : pct <= 30 ? Theme.peach : Theme.green

    function fmtTime(sec) {
        if (!sec || sec <= 0) return "—";
        const h = Math.floor(sec / 3600);
        const m = Math.floor((sec % 3600) / 60);
        return (h > 0 ? h + "h " : "") + m + "m";
    }

    visible: present
    accent: levelColor
    label: pct + "%"
    icon: Theme.batteryIcon(pct, charging)
    iconSize: Theme.iconSizeBattery
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    DetailPopup {
        id: popup
        anchorItem: root
        contentWidth: 280
        title: "Battery"
        headerIcon: Theme.batteryIcon(root.pct, root.charging)
        headerColor: root.levelColor

        Column {
            width: parent.width
            spacing: 6

            PopupRow {
                label: "Charge"
                value: root.pct + "%"
                valueColor: root.levelColor
            }
            Meter { width: parent.width; value: root.pct / 100; fill: root.levelColor }

            PopupRow {
                label: "State"
                value: root.bat ? UPowerDeviceState.toString(root.bat.state) : "—"
                valueColor: root.charging ? Theme.green : Theme.text
            }
            PopupRow {
                label: root.charging ? "Time to full" : "Time to empty"
                value: root.fmtTime(root.charging ? (root.bat ? root.bat.timeToFull : 0)
                                                  : (root.bat ? root.bat.timeToEmpty : 0))
            }
            PopupRow {
                label: root.charging ? "Charge rate" : "Discharge rate"
                value: root.bat && root.bat.changeRate > 0 ? root.bat.changeRate.toFixed(1) + " W" : "—"
            }
            PopupRow {
                label: "Health"
                visible: root.bat && root.bat.healthSupported
                value: root.bat ? Math.round(root.bat.healthPercentage * 100) + "%" : "—"
                valueColor: root.bat && root.bat.healthPercentage < 0.8 ? Theme.peach : Theme.green
            }
            PopupRow {
                label: "Energy"
                visible: root.bat && root.bat.energyCapacity > 0
                value: root.bat ? root.bat.energy.toFixed(1) + " / " + root.bat.energyCapacity.toFixed(1) + " Wh" : "—"
            }
        }
    }
}
