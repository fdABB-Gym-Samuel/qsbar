import QtQuick
import CatppuccinBar

// Network as a board row (Wi-Fi signal as the meter); click for details + Wi-Fi.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    readonly property string netState: NetInfo.netState

    icon: netState === "wifi" ? Theme.icons.wifi : netState === "eth" ? Theme.icons.ethernet : Theme.icons.wifiOff
    label: "Network"
    value: netState === "wifi" ? (NetInfo.ssid !== "" ? NetInfo.ssid : "wi-fi")
         : netState === "eth" ? "wired" : "offline"
    cells: 0
    tone: netState === "disconnected" ? "alarm" : NetInfo.captivePortal ? "attention" : "normal"
    status: netState === "disconnected" ? "no route" : NetInfo.captivePortal ? "sign in"
          : netState === "wifi" ? "wi-fi" : "ethernet"
    fill: netState === "wifi" && NetInfo.signalPct > 0 ? NetInfo.signalPct / 100 : -1
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    NetworkPopup { id: popup; anchorItem: root }
}
