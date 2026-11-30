import QtQuick
import CatppuccinBar

// Memory usage pill; click for details. Reads the shared SysInfo service.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.icons.ram
    iconSize: Theme.iconSizeChip
    accent: Theme.loadColor(SysInfo.mem)
    label: Math.round(SysInfo.mem) + "%"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    MemPopup { id: popup; anchorItem: root }
}
