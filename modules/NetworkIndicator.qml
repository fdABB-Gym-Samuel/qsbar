import Quickshell.Io
import QtQuick
import "../config"
import "../components"

// Connection status from the default route. Depends only on `ip` (iproute2);
// SSID is shown if `iwgetid` (wireless-tools) is available, otherwise omitted.
Pill {
    id: root

    property string netState: "disconnected"   // "wifi" | "eth" | "disconnected"
    property string detail: ""

    readonly property string script: `
iface=$(ip route show default 2>/dev/null | awk '{print $5; exit}')
if [ -z "$iface" ]; then
  echo disconnected
elif [ -d "/sys/class/net/$iface/wireless" ]; then
  echo "wifi $(iwgetid -r 2>/dev/null)"
else
  echo "eth $iface"
fi
`

    accent: netState === "disconnected" ? Theme.red : Theme.green
    icon: netState === "wifi" ? ""            // nf-fa-wifi
        : netState === "eth"  ? ""            // nf-fa-network_wired
        :                    ""            // nf-fa-chain_broken
    label: netState === "wifi" ? (detail !== "" ? detail : "Wi-Fi")
         : netState === "eth"  ? "Wired"
         :                    "Offline"

    Process {
        id: proc
        command: ["sh", "-c", root.script]
        stdout: StdioCollector {
            id: collector
            onStreamFinished: {
                const parts = collector.text.trim().split(/\s+/);
                root.netState = parts[0] || "disconnected";
                root.detail = parts.slice(1).join(" ");
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: proc.running = true
    }
}
