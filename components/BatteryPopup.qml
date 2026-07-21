import Quickshell.Services.UPower
import QtQuick
import "../config"

// Battery detail popup. Reads UPower directly (already a global service).
DetailPopup {
    id: popup

    readonly property var bat: UPower.displayDevice
    readonly property int pct: bat ? Math.round(bat.percentage * 100) : 0
    readonly property bool charging: bat && bat.state === UPowerDeviceState.Charging
    readonly property color levelColor: charging ? Theme.green
        : pct <= 15 ? Theme.red : pct <= 30 ? Theme.peach : Theme.green

    function fmtTime(sec) {
        if (!sec || sec <= 0) return "—";
        const h = Math.floor(sec / 3600);
        const m = Math.floor((sec % 3600) / 60);
        return (h > 0 ? h + "h " : "") + m + "m";
    }

    contentWidth: 280
    title: "Battery"
    headerIcon: Theme.batteryIcon(pct, charging)
    headerColor: levelColor

    Column {
        width: parent.width
        spacing: 6

        PopupRow {
            label: "Charge"
            value: popup.pct + "%"
            valueColor: popup.levelColor
        }
        Meter { width: parent.width; value: popup.pct / 100; fill: popup.levelColor }

        PopupRow {
            label: "State"
            value: popup.bat ? UPowerDeviceState.toString(popup.bat.state) : "—"
            valueColor: popup.charging ? Theme.green : Theme.text
        }
        PopupRow {
            label: popup.charging ? "Time to full" : "Time to empty"
            value: popup.fmtTime(popup.charging ? (popup.bat ? popup.bat.timeToFull : 0)
                                                : (popup.bat ? popup.bat.timeToEmpty : 0))
        }
        PopupRow {
            label: popup.charging ? "Charge rate" : "Discharge rate"
            value: popup.bat && popup.bat.changeRate > 0 ? popup.bat.changeRate.toFixed(1) + " W" : "—"
        }
        PopupRow {
            label: "Health"
            visible: popup.bat && popup.bat.healthSupported
            value: popup.bat ? Math.round(popup.bat.healthPercentage * 100) + "%" : "—"
            valueColor: popup.bat && popup.bat.healthPercentage < 0.8 ? Theme.peach : Theme.green
        }
    }
}
