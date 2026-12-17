import QtQuick
import CatppuccinBar

// Connection from the default route; click for details + Wi-Fi management.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    readonly property string netState: NetInfo.netState   // "wifi" | "eth" | "disconnected"

    icon: netState === "wifi" ? Theme.icons.wifi : netState === "eth" ? Theme.icons.ethernet : Theme.icons.wifiOff
    label: netState === "wifi" ? (NetInfo.ssid !== "" ? NetInfo.ssid : "wi-fi")
         : netState === "eth" ? "wired" : "offline"
    tone: netState === "disconnected" ? "alarm" : NetInfo.captivePortal ? "attention" : "normal"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    NetworkPopup { id: popup; anchorItem: root }
}
