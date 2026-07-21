import QtQuick
import "../config"

// CPU detail popup. Reads the shared SysInfo service, so it works anchored to the
// bar pill or to the dashboard tile identically.
DetailPopup {
    contentWidth: 290
    title: "CPU"
    headerIcon: Theme.icons.cpu
    headerColor: Theme.loadColor(SysInfo.cpu)

    Column {
        width: parent.width
        spacing: 6
        PopupRow { label: "Usage"; value: Math.round(SysInfo.cpu) + "%"; valueColor: Theme.loadColor(SysInfo.cpu) }
        Meter { width: parent.width; value: SysInfo.cpu / 100; fill: Theme.loadColor(SysInfo.cpu) }
        PopupRow { label: "Cores"; value: SysInfo.cores > 0 ? String(SysInfo.cores) : "—" }
        PopupRow { label: "Load avg"; value: SysInfo.load }
        PopupRow { label: "Uptime"; value: SysInfo.uptime }
    }
}
