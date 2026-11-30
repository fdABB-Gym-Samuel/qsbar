pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Shared network status from the default route, polled once for the whole shell.
// Needs `ip` (iproute2). SSID/signal use iwgetid + /proc/net/wireless if present.
Singleton {
    id: root

    property string netState: "disconnected"   // "wifi" | "eth" | "disconnected"
    property string iface: ""
    property string ip: ""
    property string ssid: ""
    property int    signalPct: 0
    property string gateway: ""
    // NetworkManager connectivity: "full" | "portal" | "limited" | "none" | "unknown".
    // "portal" means a captive portal (web sign-in) stands between us and the net.
    property string connectivity: "unknown"
    readonly property bool captivePortal: connectivity === "portal"

    readonly property string script: `
iface=$(ip route show default 2>/dev/null | awk '{print $5; exit}')
gw=$(ip route show default 2>/dev/null | awk '{print $3; exit}')
if [ -z "$iface" ]; then echo "state=disconnected"; exit 0; fi
ip4=$(ip -4 -o addr show "$iface" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -1)
echo "iface=$iface"; echo "ip=$ip4"; echo "gw=$gw"
if [ -d "/sys/class/net/$iface/wireless" ]; then
  echo "state=wifi"
  echo "ssid=$(iwgetid -r 2>/dev/null)"
  echo "signal=$(awk -v i="$iface:" '$1==i {q=$3; gsub(/\\./,"",q); print q}' /proc/net/wireless 2>/dev/null | head -1)"
else
  echo "state=eth"
fi
if command -v nmcli >/dev/null 2>&1; then
  echo "conn=$(nmcli -t networking connectivity 2>/dev/null)"
fi
`

    Process {
        id: proc
        command: ["sh", "-c", root.script]
        stdout: StdioCollector {
            id: collector
            onStreamFinished: {
                let st = "disconnected", ifc = "", ip4 = "", ss = "", sig = 0, gw = "", conn = "unknown";
                for (const line of collector.text.trim().split("\n")) {
                    const i = line.indexOf("=");
                    if (i < 0) continue;
                    const k = line.slice(0, i), v = line.slice(i + 1);
                    if (k === "state") st = v;
                    else if (k === "iface") ifc = v;
                    else if (k === "ip") ip4 = v;
                    else if (k === "ssid") ss = v;
                    else if (k === "signal") sig = Math.round(Math.min(100, (Number(v) / 70) * 100));
                    else if (k === "gw") gw = v;
                    else if (k === "conn") conn = v || "unknown";
                }
                root.netState = st; root.iface = ifc; root.ip = ip4;
                root.ssid = ss; root.signalPct = sig; root.gateway = gw;
                root.connectivity = conn;
            }
        }
    }

    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: proc.running = true
    }
}
