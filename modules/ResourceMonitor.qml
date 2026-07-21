import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../config"
import "../components"

// CPU + RAM usage. Reads /proc directly (no external deps beyond coreutils).
RowLayout {
    id: root
    spacing: Theme.gap

    property real cpu: 0      // 0..100
    property real mem: 0      // 0..100

    // previous /proc/stat totals for delta calculation
    property double _prevTotal: 0
    property double _prevIdle: 0

    function _loadColor(v) {
        if (v >= 85) return Theme.red;
        if (v >= 60) return Theme.peach;
        return Theme.green;
    }

    function _parse(txt) {
        const lines = txt.split("\n");
        let memTotal = 0, memAvail = 0;
        for (const line of lines) {
            if (line.startsWith("cpu ")) {
                const p = line.trim().split(/\s+/).slice(1).map(Number);
                const total = p.reduce((a, b) => a + b, 0);
                const idle = (p[3] || 0) + (p[4] || 0);   // idle + iowait
                const dTotal = total - root._prevTotal;
                const dIdle = idle - root._prevIdle;
                if (root._prevTotal > 0 && dTotal > 0)
                    root.cpu = Math.max(0, Math.min(100, (1 - dIdle / dTotal) * 100));
                root._prevTotal = total;
                root._prevIdle = idle;
            } else if (line.startsWith("MemTotal:")) {
                memTotal = Number(line.replace(/[^0-9]/g, ""));
            } else if (line.startsWith("MemAvailable:")) {
                memAvail = Number(line.replace(/[^0-9]/g, ""));
            }
        }
        if (memTotal > 0)
            root.mem = (1 - memAvail / memTotal) * 100;
    }

    Process {
        id: proc
        command: ["cat", "/proc/stat", "/proc/meminfo"]
        stdout: StdioCollector {
            id: collector
            onStreamFinished: root._parse(collector.text)
        }
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }

    Pill {
        icon: ""                          // nf-fa-microchip
        accent: root._loadColor(root.cpu)
        label: Math.round(root.cpu) + "%"
    }

    Pill {
        icon: ""                          // nf-fa-memory
        accent: root._loadColor(root.mem)
        label: Math.round(root.mem) + "%"
    }
}
