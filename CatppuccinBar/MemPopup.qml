import QtQuick

// Memory detail popup. Reads the shared SysInfo service.
DetailPopup {
    contentWidth: 360
    title: "Memory"
    headerIcon: Theme.icons.ram
    headerColor: Theme.loadColor(SysInfo.mem)

    Column {
        width: parent.width
        spacing: 10
        FlapText { text: Math.round(SysInfo.mem) + "%"; cells: 4; alignRight: true; dims: Theme.flapPopup; ink: Theme.loadColor(SysInfo.mem) }
        Meter { width: parent.width; value: SysInfo.mem / 100; tone: Theme.loadTone(SysInfo.mem) }
        PopupRow { label: "RAM used"; value: SysInfo.memUsed.toFixed(1) + " / " + SysInfo.memTotal.toFixed(1) + " GiB"; valueColor: Theme.loadColor(SysInfo.mem) }
        PopupRow { label: "RAM free"; value: (SysInfo.memTotal - SysInfo.memUsed).toFixed(1) + " GiB" }
        PopupRow {
            label: "Swap"
            visible: SysInfo.swapTotal > 0
            value: SysInfo.swapUsed.toFixed(1) + " / " + SysInfo.swapTotal.toFixed(1) + " GiB"
        }
        Meter { width: parent.width; visible: SysInfo.swapTotal > 0; value: SysInfo.swapTotal > 0 ? SysInfo.swapUsed / SysInfo.swapTotal : 0; fill: Theme.letter }
    }
}
