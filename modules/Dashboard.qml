import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts
import "../config"
import "../components"

// The expanded "square" shown when the workspace is empty: the time proudly on
// top, and each piece of system data in its own tile with transparent gaps.
Item {
    id: dash

    // ----- Audio (default sink) -----
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property bool muted: audio ? audio.muted : false
    readonly property real volume: audio ? audio.volume : 0
    PwObjectTracker { objects: dash.sink ? [dash.sink] : [] }

    // ----- Battery (UPower) -----
    readonly property var bat: UPower.displayDevice
    readonly property bool batPresent: bat && bat.isLaptopBattery
    readonly property int  batPct: bat ? Math.round(bat.percentage * 100) : 0
    readonly property bool charging: bat && bat.state === UPowerDeviceState.Charging
    readonly property color batColor: charging ? Theme.green
        : batPct <= 15 ? Theme.red : batPct <= 30 ? Theme.peach : Theme.green

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.tileGap

        // ----- The proud clock -----
        Tile {
            Layout.fillWidth: true
            Layout.preferredHeight: 126

            Column {
                anchors.centerIn: parent
                spacing: 2

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(clock.date, "HH:mm")
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.clockBigSize
                    font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(clock.date, "dddd d MMMM")
                    color: Theme.subtext0
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
            }
        }

        // ----- System data, one area each -----
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            rowSpacing: Theme.tileGap
            columnSpacing: Theme.tileGap

            StatTile {
                Layout.fillWidth: true
                Layout.fillHeight: true
                icon: Theme.icons.cpu
                label: "CPU"
                accent: Theme.loadColor(SysInfo.cpu)
                value: Math.round(SysInfo.cpu) + "%"
                fill: SysInfo.cpu / 100
            }
            StatTile {
                Layout.fillWidth: true
                Layout.fillHeight: true
                icon: Theme.icons.ram
                label: "Memory"
                accent: Theme.loadColor(SysInfo.mem)
                value: Math.round(SysInfo.mem) + "%"
                fill: SysInfo.mem / 100
            }
            StatTile {
                Layout.fillWidth: true
                Layout.fillHeight: true
                icon: NetInfo.netState === "wifi" ? Theme.icons.wifi
                    : NetInfo.netState === "eth"  ? Theme.icons.ethernet
                    :                               Theme.icons.wifiOff
                label: "Network"
                accent: NetInfo.netState === "disconnected" ? Theme.red : Theme.green
                value: NetInfo.netState === "wifi" ? (NetInfo.ssid !== "" ? NetInfo.ssid : "Wi-Fi")
                     : NetInfo.netState === "eth"  ? "Wired"
                     :                               "Offline"
                fill: NetInfo.netState === "wifi" && NetInfo.signalPct > 0 ? NetInfo.signalPct / 100 : -1
            }
            StatTile {
                Layout.fillWidth: true
                Layout.fillHeight: true
                icon: Theme.volumeIcon(dash.volume, dash.muted)
                label: "Volume"
                accent: dash.muted ? Theme.overlay0 : Theme.sky
                value: dash.muted ? "Muted" : Math.round(dash.volume * 100) + "%"
                fill: dash.muted ? 0 : dash.volume
            }
        }

        // ----- Battery (only on machines that have one) -----
        StatTile {
            Layout.fillWidth: true
            Layout.preferredHeight: 58
            visible: dash.batPresent
            icon: Theme.batteryIcon(dash.batPct, dash.charging)
            label: dash.charging ? "Battery — charging" : "Battery"
            accent: dash.batColor
            value: dash.batPct + "%"
            fill: dash.batPct / 100
        }
    }
}
