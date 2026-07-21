import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../config"
import "../components"

// CPU + RAM pills; clicking either opens a details popup.
// Reads /proc directly; top-process list uses `ps` (procps) while the popup is open.
RowLayout {
    id: root
    spacing: Theme.gap

    property real cpu: 0            // 0..100
    property real mem: 0           // 0..100
    property real memUsed: 0       // GiB
    property real memTotal: 0      // GiB
    property real swapUsed: 0      // GiB
    property real swapTotal: 0     // GiB
    property int  cores: 0
    property string load: "—"
    property string uptime: "—"
    property var procs: []

    property double _prevTotal: 0
    property double _prevIdle: 0

    function _fmtUptime(sec) {
        const d = Math.floor(sec / 86400);
        const h = Math.floor((sec % 86400) / 3600);
        const m = Math.floor((sec % 3600) / 60);
        return (d > 0 ? d + "d " : "") + (h > 0 || d > 0 ? h + "h " : "") + m + "m";
    }

    function _parse(txt) {
        const lines = txt.split("\n");
        let memTotalKb = 0, memAvailKb = 0, swapTotalKb = 0, swapFreeKb = 0, coreCount = 0;
        for (const line of lines) {
            if (line.startsWith("cpu")) {
                if (/^cpu[0-9]/.test(line)) { coreCount++; continue; }
                if (line.startsWith("cpu ")) {
                    const p = line.trim().split(/\s+/).slice(1).map(Number);
                    const total = p.reduce((a, b) => a + b, 0);
                    const idle = (p[3] || 0) + (p[4] || 0);
                    const dTotal = total - root._prevTotal;
                    const dIdle = idle - root._prevIdle;
                    if (root._prevTotal > 0 && dTotal > 0)
                        root.cpu = Math.max(0, Math.min(100, (1 - dIdle / dTotal) * 100));
                    root._prevTotal = total;
                    root._prevIdle = idle;
                }
            } else if (line.startsWith("MemTotal:")) memTotalKb = Number(line.replace(/[^0-9]/g, ""));
            else if (line.startsWith("MemAvailable:")) memAvailKb = Number(line.replace(/[^0-9]/g, ""));
            else if (line.startsWith("SwapTotal:")) swapTotalKb = Number(line.replace(/[^0-9]/g, ""));
            else if (line.startsWith("SwapFree:")) swapFreeKb = Number(line.replace(/[^0-9]/g, ""));
            else if (/^[0-9]+\.[0-9]+ [0-9]+\.[0-9]+ [0-9]+\.[0-9]+/.test(line)) {
                const l = line.trim().split(/\s+/);
                root.load = l[0] + "  " + l[1] + "  " + l[2];   // /proc/loadavg
            } else if (/^[0-9]+\.[0-9]+ [0-9]+\.[0-9]+$/.test(line.trim())) {
                root.uptime = root._fmtUptime(Number(line.trim().split(/\s+/)[0]));   // /proc/uptime
            }
        }
        if (coreCount > 0) root.cores = coreCount;
        if (memTotalKb > 0) {
            root.mem = (1 - memAvailKb / memTotalKb) * 100;
            root.memTotal = memTotalKb / 1048576;
            root.memUsed = (memTotalKb - memAvailKb) / 1048576;
        }
        if (swapTotalKb > 0) {
            root.swapTotal = swapTotalKb / 1048576;
            root.swapUsed = (swapTotalKb - swapFreeKb) / 1048576;
        }
    }

    Process {
        id: proc
        command: ["sh", "-c", "cat /proc/stat /proc/meminfo /proc/loadavg /proc/uptime"]
        stdout: StdioCollector {
            id: collector
            onStreamFinished: root._parse(collector.text)
        }
    }

    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: proc.running = true
    }

    // Top processes — only polled while the popup is open.
    Process {
        id: psProc
        command: ["sh", "-c", "ps -eo pcpu=,comm= --sort=-pcpu 2>/dev/null | head -5"]
        stdout: StdioCollector {
            id: psCollector
            onStreamFinished: {
                root.procs = psCollector.text.trim().split("\n").filter(l => l.length > 0).map(l => {
                    const m = l.trim().match(/^([0-9.]+)\s+(.*)$/);
                    return m ? { cpu: m[1], name: m[2] } : { cpu: "?", name: l.trim() };
                });
            }
        }
    }
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: popup.visible
        onTriggered: psProc.running = true
    }

    Pill {
        id: cpuPill
        icon: Theme.icons.cpu
        accent: Theme.loadColor(root.cpu)
        label: Math.round(root.cpu) + "%"
        active: popup.visible
        onClicked: popup.visible = !popup.visible
    }

    Pill {
        id: ramPill
        icon: Theme.icons.ram
        accent: Theme.loadColor(root.mem)
        label: Math.round(root.mem) + "%"
        active: popup.visible
        onClicked: popup.visible = !popup.visible
    }

    DetailPopup {
        id: popup
        anchorItem: root
        contentWidth: 300
        title: "System"
        headerIcon: Theme.icons.gauge
        headerColor: Theme.mauve

        Column {
            width: parent.width
            spacing: 6

            PopupRow { label: "CPU";  value: Math.round(root.cpu) + "%   (" + root.cores + " cores)"; valueColor: Theme.loadColor(root.cpu) }
            Meter { width: parent.width; value: root.cpu / 100; fill: Theme.loadColor(root.cpu) }
            PopupRow { label: "Memory"; value: root.memUsed.toFixed(1) + " / " + root.memTotal.toFixed(1) + " GiB"; valueColor: Theme.loadColor(root.mem) }
            Meter { width: parent.width; value: root.mem / 100; fill: Theme.loadColor(root.mem) }
            PopupRow {
                label: "Swap"
                visible: root.swapTotal > 0
                value: root.swapUsed.toFixed(1) + " / " + root.swapTotal.toFixed(1) + " GiB"
            }
            PopupRow { label: "Load avg"; value: root.load }
            PopupRow { label: "Uptime"; value: root.uptime }
        }

        Rectangle { width: parent.width; height: 1; color: Theme.surface0; visible: root.procs.length > 0 }

        Column {
            width: parent.width
            spacing: 5
            visible: root.procs.length > 0

            Text {
                text: "Top processes"
                color: Theme.subtext1
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                font.bold: true
            }
            Repeater {
                model: root.procs
                delegate: PopupRow {
                    required property var modelData
                    label: modelData.name
                    value: modelData.cpu + "%"
                    valueColor: Theme.peach
                }
            }
        }
    }
}
