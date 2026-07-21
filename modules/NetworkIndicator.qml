import QtQuick
import "../config"
import "../components"

// Connection status from the default route; click for details.
// Values come from the shared NetInfo service (polled once for the whole shell).
Pill {
    id: root

    readonly property string netState: NetInfo.netState   // "wifi" | "eth" | "disconnected"
    readonly property string iface: NetInfo.iface
    readonly property string ip: NetInfo.ip
    readonly property string ssid: NetInfo.ssid
    readonly property int    signalPct: NetInfo.signalPct
    readonly property string gateway: NetInfo.gateway

    accent: netState === "disconnected" ? Theme.red : Theme.green
    iconSize: Theme.iconSizeSmall
    icon: netState === "wifi" ? Theme.icons.wifi
        : netState === "eth"  ? Theme.icons.ethernet
        :                       Theme.icons.wifiOff
    label: netState === "wifi" ? (ssid !== "" ? ssid : "Wi-Fi")
         : netState === "eth"  ? "Wired"
         :                       "Offline"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    DetailPopup {
        id: popup
        anchorItem: root
        contentWidth: 290
        title: "Network"
        headerIcon: root.netState === "wifi" ? Theme.icons.wifi
                  : root.netState === "eth"  ? Theme.icons.ethernet
                  :                            Theme.icons.wifiOff
        headerColor: root.netState === "disconnected" ? Theme.red : Theme.green

        Column {
            width: parent.width
            spacing: 6

            PopupRow { label: "SSID"; value: root.ssid || "—"; visible: root.netState === "wifi" }

            PopupRow { label: "Signal"; value: root.signalPct + "%"; visible: root.netState === "wifi" && root.signalPct > 0 }
            Meter {
                width: parent.width
                visible: root.netState === "wifi" && root.signalPct > 0
                value: root.signalPct / 100
                fill: root.signalPct > 60 ? Theme.green : root.signalPct > 30 ? Theme.peach : Theme.red
            }

            PopupRow { label: "IP address"; value: root.ip || "—"; visible: root.ip !== "" }
        }

        Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

        // Wi-Fi management (toggle, scan, connect) via nmcli.
        WifiMenu {
            id: wifiMenu
            width: parent.width
            active: popup.isOpen
        }
    }
}
