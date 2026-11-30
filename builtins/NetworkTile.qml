import QtQuick
import CatppuccinBar

// Network status tile (Wi-Fi signal as a meter); click for details + Wi-Fi management.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: NetInfo.netState === "wifi" ? Theme.icons.wifi
        : NetInfo.netState === "eth"  ? Theme.icons.ethernet
        :                               Theme.icons.wifiOff
    label: "Network"
    accent: NetInfo.netState === "disconnected" ? Theme.red : Theme.green
    value: NetInfo.netState === "wifi" ? (NetInfo.ssid !== "" ? NetInfo.ssid : "Wi-Fi")
         : NetInfo.netState === "eth"  ? "Wired"
         :                               "Offline"
    fill: NetInfo.netState === "wifi" && NetInfo.signalPct > 0 ? NetInfo.signalPct / 100 : -1
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    NetworkPopup { id: popup; anchorItem: root }
}
