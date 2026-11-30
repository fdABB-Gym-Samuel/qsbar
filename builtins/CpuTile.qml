import QtQuick
import CatppuccinBar

// CPU usage tile with a load meter; click for details.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.icons.cpu
    label: "CPU"
    accent: Theme.loadColor(SysInfo.cpu)
    value: Math.round(SysInfo.cpu) + "%"
    fill: SysInfo.cpu / 100
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    CpuPopup { id: popup; anchorItem: root }
}
