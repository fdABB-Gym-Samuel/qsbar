import QtQuick
import CatppuccinBar

// Connection status from the default route; click for details + Wi-Fi management.
// Values come from the shared NetInfo service; the popup is a shared component.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    readonly property string netState: NetInfo.netState   // "wifi" | "eth" | "disconnected"

    accent: netState === "disconnected" ? Theme.red : Theme.green
    iconSize: Theme.iconSizeSmall
    icon: netState === "wifi" ? Theme.icons.wifi
        : netState === "eth"  ? Theme.icons.ethernet
        :                       Theme.icons.wifiOff
    label: netState === "wifi" ? (NetInfo.ssid !== "" ? NetInfo.ssid : "Wi-Fi")
         : netState === "eth"  ? "Wired"
         :                       "Offline"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    NetworkPopup { id: popup; anchorItem: root }
}
