import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../config"
import "../components"

// CPU and RAM pills, each opening its own focused popup.
// Reads /proc directly; per-popup top-process lists use `ps` while open.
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
    property var cpuProcs: []
    property var memProcs: []

    property double _prevTotal: 0
    property double _prevIdle: 0

    function _fmtUptime(sec) {
        const d = Math.floor(sec / 86400);
        const h = Math.floor((sec % 86400) / 3600);
        const m = Math.floor((sec % 3600) / 60);
        return (d > 0 ? d + "d " : "") + (h > 0 || d > 0 ? h + "h " : "") + m + "m";
    }

    function _parseProcs(txt) {
        return txt.trim().split("\n").filter(l => l.length > 0).map(l => {
            const m = l.trim().match(/^([0-9.]+)\s+(.*)$/);
            return m ? { val: m[1], name: m[2] } : { val: "?", name: l.trim() };
        });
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
        stdout: StdioCollector { id: collector; onStreamFinished: root._parse(collector.text) }
    }
    Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: proc.running = true
    }

    // Top CPU processes — polled only while the CPU popup is open.
    Process {
        id: cpuPs
        command: ["sh", "-c", "ps -eo pcpu=,comm= --sort=-pcpu 2>/dev/null | head -5"]
        stdout: StdioCollector { id: cpuPsC; onStreamFinished: root.cpuProcs = root._parseProcs(cpuPsC.text) }
    }
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: cpuPopup.isOpen
        onTriggered: cpuPs.running = true
    }

    // Top memory processes — polled only while the Memory popup is open.
    Process {
        id: memPs
        command: ["sh", "-c", "ps -eo pmem=,comm= --sort=-pmem 2>/dev/null | head -5"]
        stdout: StdioCollector { id: memPsC; onStreamFinished: root.memProcs = root._parseProcs(memPsC.text) }
    }
    Timer {
        interval: 2000; repeat: true; triggeredOnStart: true
        running: memPopup.isOpen
        onTriggered: memPs.running = true
    }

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

            Rectangle { width: parent.width; height: 1; color: Theme.surface0; visible: root.cpuProcs.length > 0 }
            Column {
                width: parent.width
                spacing: 5
                visible: root.cpuProcs.length > 0
                Text { text: "Top by CPU"; color: Theme.subtext1; font.family: Theme.font; font.pixelSize: Theme.fontSizeSmall; font.bold: true }
                Repeater {
                    model: root.cpuProcs
                    delegate: PopupRow {
                        required property var modelData
                        label: modelData.name; value: modelData.val + "%"; valueColor: Theme.peach
                    }
                }
            }
        }
    }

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

            Rectangle { width: parent.width; height: 1; color: Theme.surface0; visible: root.memProcs.length > 0 }
            Column {
                width: parent.width
                spacing: 5
                visible: root.memProcs.length > 0
                Text { text: "Top by memory"; color: Theme.subtext1; font.family: Theme.font; font.pixelSize: Theme.fontSizeSmall; font.bold: true }
                Repeater {
                    model: root.memProcs
                    delegate: PopupRow {
                        required property var modelData
                        label: modelData.name; value: modelData.val + "%"; valueColor: Theme.mauve
                    }
                }
            }
        }
    }
}
