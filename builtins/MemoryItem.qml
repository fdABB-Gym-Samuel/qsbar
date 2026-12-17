import QtQuick
import CatppuccinBar

// Memory use in flap cells; click for details. Reads the shared SysInfo service.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    caption: "MEM"
    label: String(Math.round(SysInfo.mem))
    cells: 2
    tone: Theme.loadTone(SysInfo.mem)
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    MemPopup { id: popup; anchorItem: root }
}
