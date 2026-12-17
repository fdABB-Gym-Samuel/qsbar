import QtQuick
import CatppuccinBar

// CPU use as a board row with a segmented meter; click for details.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.icons.cpu
    label: "CPU"
    value: Math.round(SysInfo.cpu) + "%"
    tone: Theme.loadTone(SysInfo.cpu)
    status: tone === "alarm" ? "max" : tone === "attention" ? "high" : "normal"
    fill: SysInfo.cpu / 100
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    CpuPopup { id: popup; anchorItem: root }
}
