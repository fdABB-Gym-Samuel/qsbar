import QtQuick
import CatppuccinBar

// Memory use as a board row with a segmented meter; click for details.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.icons.ram
    label: "Memory"
    value: Math.round(SysInfo.mem) + "%"
    tone: Theme.loadTone(SysInfo.mem)
    status: tone === "alarm" ? "max" : tone === "attention" ? "high" : "normal"
    fill: SysInfo.mem / 100
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    MemPopup { id: popup; anchorItem: root }
}
