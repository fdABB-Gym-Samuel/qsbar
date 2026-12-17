import QtQuick

// CPU detail popup. Reads the shared SysInfo service, so it works anchored to the
// bar pill or to the dashboard tile identically.
DetailPopup {
    contentWidth: 360
    title: "CPU"
    headerIcon: Theme.icons.cpu
    headerColor: Theme.loadColor(SysInfo.cpu)

    Column {
        width: parent.width
        spacing: 10
        FlapText { text: Math.round(SysInfo.cpu) + "%"; cells: 4; alignRight: true; dims: Theme.flapPopup; ink: Theme.loadColor(SysInfo.cpu) }
        Meter { width: parent.width; value: SysInfo.cpu / 100; tone: Theme.loadTone(SysInfo.cpu) }
        PopupRow { label: "Cores"; value: SysInfo.cores > 0 ? String(SysInfo.cores) : "—" }
        PopupRow { label: "Load avg"; value: SysInfo.load }
        PopupRow { label: "Uptime"; value: SysInfo.uptime }
    }
}
