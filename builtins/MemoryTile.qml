import QtQuick
import CatppuccinBar

// Memory usage tile with a meter; click for details.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.icons.ram
    label: "Memory"
    accent: Theme.loadColor(SysInfo.mem)
    value: Math.round(SysInfo.mem) + "%"
    fill: SysInfo.mem / 100
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    MemPopup { id: popup; anchorItem: root }
}
