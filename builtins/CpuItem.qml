import QtQuick
import CatppuccinBar

// Cpu use in flap cells; click for details. Reads the shared SysInfo service.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    caption: "CPU"
    label: String(Math.round(SysInfo.cpu))
    cells: 2
    tone: Theme.loadTone(SysInfo.cpu)
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    CpuPopup { id: popup; anchorItem: root }
}
