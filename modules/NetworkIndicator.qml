import Quickshell.Io
import QtQuick
import "../config"
import "../components"

// Connection status from the default route; click for details.
// Needs `ip` (iproute2). SSID/signal use iwgetid + /proc/net/wireless if present.
Pill {
    id: root

    property string netState: "disconnected"   // "wifi" | "eth" | "disconnected"
    property string iface: ""
    property string ip: ""
    property string ssid: ""
    property int    signalPct: 0
    property string gateway: ""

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
`

    accent: netState === "disconnected" ? Theme.red : Theme.green
    icon: netState === "wifi" ? Theme.icons.wifi
        : netState === "eth"  ? Theme.icons.ethernet
        :                       Theme.icons.wifiOff
    label: netState === "wifi" ? (ssid !== "" ? ssid : "Wi-Fi")
         : netState === "eth"  ? "Wired"
         :                       "Offline"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)

    Process {
        id: proc
        command: ["sh", "-c", root.script]
        stdout: StdioCollector {
            id: collector
            onStreamFinished: {
                let st = "disconnected", ifc = "", ip4 = "", ss = "", sig = 0, gw = "";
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
                }
                root.netState = st; root.iface = ifc; root.ip = ip4;
                root.ssid = ss; root.signalPct = sig; root.gateway = gw;
            }
        }
    }

    Timer {
        interval: 5000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: proc.running = true
    }

    DetailPopup {
        id: popup
        anchorItem: root
        contentWidth: 290
        title: "Network"
        headerIcon: root.netState === "wifi" ? Theme.icons.wifi
                  : root.netState === "eth"  ? Theme.icons.ethernet
                  :                            Theme.icons.wifiOff
        headerColor: root.netState === "disconnected" ? Theme.red : Theme.green

        // Grab keyboard focus only while typing a Wi-Fi password.
        grabFocus: wifiMenu.needsPassword

        Column {
            width: parent.width
            spacing: 6

            PopupRow {
                label: "Status"
                value: root.netState === "wifi" ? "Wi-Fi" : root.netState === "eth" ? "Ethernet" : "Disconnected"
                valueColor: root.netState === "disconnected" ? Theme.red : Theme.green
            }
            PopupRow { label: "Interface"; value: root.iface || "—"; visible: root.netState !== "disconnected" }
            PopupRow { label: "SSID"; value: root.ssid || "—"; visible: root.netState === "wifi" }

            PopupRow { label: "Signal"; value: root.signalPct + "%"; visible: root.netState === "wifi" && root.signalPct > 0 }
            Meter {
                width: parent.width
                visible: root.netState === "wifi" && root.signalPct > 0
                value: root.signalPct / 100
                fill: root.signalPct > 60 ? Theme.green : root.signalPct > 30 ? Theme.peach : Theme.red
            }

            PopupRow { label: "IP address"; value: root.ip || "—"; visible: root.ip !== "" }
            PopupRow { label: "Gateway"; value: root.gateway || "—"; visible: root.gateway !== "" }
        }

        Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

        // Wi-Fi management (toggle, scan, connect) via nmcli.
        WifiMenu {
            id: wifiMenu
            width: parent.width
            active: popup.isOpen
        }
    }
}
