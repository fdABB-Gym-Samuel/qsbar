import QtQuick
import "../config"
import "../modules"

// Network detail popup + Wi-Fi management. Reads the shared NetInfo service.
DetailPopup {
    id: popup
    contentWidth: 290
    title: "Network"
    headerIcon: NetInfo.netState === "wifi" ? Theme.icons.wifi
              : NetInfo.netState === "eth"  ? Theme.icons.ethernet
              :                               Theme.icons.wifiOff
    headerColor: NetInfo.netState === "disconnected" ? Theme.red : Theme.green

    Column {
        width: parent.width
        spacing: 6

        PopupRow { label: "SSID"; value: NetInfo.ssid || "—"; visible: NetInfo.netState === "wifi" }

        PopupRow { label: "Signal"; value: NetInfo.signalPct + "%"; visible: NetInfo.netState === "wifi" && NetInfo.signalPct > 0 }
        Meter {
            width: parent.width
            visible: NetInfo.netState === "wifi" && NetInfo.signalPct > 0
            value: NetInfo.signalPct / 100
            fill: NetInfo.signalPct > 60 ? Theme.green : NetInfo.signalPct > 30 ? Theme.peach : Theme.red
        }

        PopupRow { label: "IP address"; value: NetInfo.ip || "—"; visible: NetInfo.ip !== "" }
    }

    Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

    // Wi-Fi management (toggle, scan, connect) via nmcli.
    WifiMenu {
        width: parent.width
        active: popup.isOpen
    }
}
