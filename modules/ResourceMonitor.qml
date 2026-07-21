import QtQuick
import QtQuick.Layouts
import "../config"
import "../components"

// CPU and RAM pills, each opening its own focused popup.
// Values come from the shared SysInfo service; popups are shared components.
RowLayout {
    id: root
    spacing: Theme.gap

    // ---- CPU pill + popup ----
    Pill {
        id: cpuPill
        icon: Theme.icons.cpu
        iconSize: Theme.iconSizeChip
        accent: Theme.loadColor(SysInfo.cpu)
        label: Math.round(SysInfo.cpu) + "%"
        active: cpuPopup.isOpen
        onClicked: PopupManager.toggle(cpuPopup)

        CpuPopup { id: cpuPopup; anchorItem: cpuPill }
    }

    Separator {}

    // ---- RAM pill + popup ----
    Pill {
        id: ramPill
        icon: Theme.icons.ram
        iconSize: Theme.iconSizeChip
        accent: Theme.loadColor(SysInfo.mem)
        label: Math.round(SysInfo.mem) + "%"
        active: memPopup.isOpen
        onClicked: PopupManager.toggle(memPopup)

        MemPopup { id: memPopup; anchorItem: ramPill }
    }
}
