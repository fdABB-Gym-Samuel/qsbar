import QtQuick
import "../config"

// Memory detail popup. Reads the shared SysInfo service.
DetailPopup {
    contentWidth: 290
    title: "Memory"
    headerIcon: Theme.icons.ram
    headerColor: Theme.loadColor(SysInfo.mem)

    Column {
        width: parent.width
        spacing: 6
        PopupRow { label: "RAM used"; value: SysInfo.memUsed.toFixed(1) + " / " + SysInfo.memTotal.toFixed(1) + " GiB"; valueColor: Theme.loadColor(SysInfo.mem) }
        Meter { width: parent.width; value: SysInfo.mem / 100; fill: Theme.loadColor(SysInfo.mem) }
        PopupRow { label: "RAM free"; value: (SysInfo.memTotal - SysInfo.memUsed).toFixed(1) + " GiB" }
        PopupRow {
            label: "Swap"
            visible: SysInfo.swapTotal > 0
            value: SysInfo.swapUsed.toFixed(1) + " / " + SysInfo.swapTotal.toFixed(1) + " GiB"
        }
        Meter { width: parent.width; visible: SysInfo.swapTotal > 0; value: SysInfo.swapTotal > 0 ? SysInfo.swapUsed / SysInfo.swapTotal : 0; fill: Theme.mauve }
    }
}
