import QtQuick
import QtQuick.Layouts
import "../config"
import "../components"

// CPU and RAM pills, each opening its own focused popup.
// Values come from the shared SysInfo service (polled once for the whole shell).
RowLayout {
    id: root
    spacing: Theme.gap

    readonly property real cpu: SysInfo.cpu
    readonly property real mem: SysInfo.mem
    readonly property real memUsed: SysInfo.memUsed
    readonly property real memTotal: SysInfo.memTotal
    readonly property real swapUsed: SysInfo.swapUsed
    readonly property real swapTotal: SysInfo.swapTotal
    readonly property int  cores: SysInfo.cores
    readonly property string load: SysInfo.load
    readonly property string uptime: SysInfo.uptime

    // ---- CPU pill + popup ----
    Pill {
        id: cpuPill
        icon: Theme.icons.cpu
        iconSize: Theme.iconSizeChip
        accent: Theme.loadColor(root.cpu)
        label: Math.round(root.cpu) + "%"
        active: cpuPopup.isOpen
        onClicked: PopupManager.toggle(cpuPopup)

        DetailPopup {
            id: cpuPopup
            anchorItem: cpuPill
            contentWidth: 290
            title: "CPU"
            headerIcon: Theme.icons.cpu
            headerColor: Theme.loadColor(root.cpu)

            Column {
                width: parent.width
                spacing: 6
                PopupRow { label: "Usage"; value: Math.round(root.cpu) + "%"; valueColor: Theme.loadColor(root.cpu) }
                Meter { width: parent.width; value: root.cpu / 100; fill: Theme.loadColor(root.cpu) }
                PopupRow { label: "Cores"; value: root.cores > 0 ? String(root.cores) : "—" }
                PopupRow { label: "Load avg"; value: root.load }
                PopupRow { label: "Uptime"; value: root.uptime }
            }
        }
    }

    Separator {}

    // ---- RAM pill + popup ----
    Pill {
        id: ramPill
        icon: Theme.icons.ram
        iconSize: Theme.iconSizeChip
        accent: Theme.loadColor(root.mem)
        label: Math.round(root.mem) + "%"
        active: memPopup.isOpen
        onClicked: PopupManager.toggle(memPopup)

        DetailPopup {
            id: memPopup
            anchorItem: ramPill
            contentWidth: 290
            title: "Memory"
            headerIcon: Theme.icons.ram
            headerColor: Theme.loadColor(root.mem)

            Column {
                width: parent.width
                spacing: 6
                PopupRow { label: "RAM used"; value: root.memUsed.toFixed(1) + " / " + root.memTotal.toFixed(1) + " GiB"; valueColor: Theme.loadColor(root.mem) }
                Meter { width: parent.width; value: root.mem / 100; fill: Theme.loadColor(root.mem) }
                PopupRow { label: "RAM free"; value: (root.memTotal - root.memUsed).toFixed(1) + " GiB" }
                PopupRow {
                    label: "Swap"
                    visible: root.swapTotal > 0
                    value: root.swapUsed.toFixed(1) + " / " + root.swapTotal.toFixed(1) + " GiB"
                }
                Meter { width: parent.width; visible: root.swapTotal > 0; value: root.swapTotal > 0 ? root.swapUsed / root.swapTotal : 0; fill: Theme.mauve }
            }
        }
    }
}
