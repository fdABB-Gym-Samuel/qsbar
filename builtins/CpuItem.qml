import QtQuick
import CatppuccinBar

// CPU usage pill; click for details. Reads the shared SysInfo service.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.icons.cpu
    iconSize: Theme.iconSizeChip
    accent: Theme.loadColor(SysInfo.cpu)
    label: Math.round(SysInfo.cpu) + "%"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    CpuPopup { id: popup; anchorItem: root }
}
