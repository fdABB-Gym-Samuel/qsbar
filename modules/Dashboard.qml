import Quickshell
import Quickshell.Services.UPower
import QtQuick
import "../config"
import "../components"

// The expanded "square": the time proudly up top, and each datum in its own tile,
// puzzled together in a bento mosaic of varied sizes with transparent gaps.
// Every data tile is interactive and opens the same detail popup as the bar.
Item {
    id: dash

    // ----- Battery (UPower) -----
    readonly property var bat: UPower.displayDevice
    readonly property bool batPresent: bat && bat.isLaptopBattery
    readonly property int  batPct: bat ? Math.round(bat.percentage * 100) : 0
    readonly property bool charging: bat && bat.state === UPowerDeviceState.Charging
    readonly property color batColor: charging ? Theme.green
        : batPct <= 15 ? Theme.red : batPct <= 30 ? Theme.peach : Theme.green

    readonly property bool btShown: BluetoothService.available

    // ----- Bento geometry (derived from the square, so it scales with expandSize) -----
    readonly property int g: Theme.tileGap
    // Three horizontal bands: clock/bt · cpu/mem/net · volume/battery
    readonly property real hTop: Math.round(height * 0.365)
    readonly property real hBot: Math.round(height * 0.30)
    readonly property real hMid: height - hTop - hBot - 2 * g
    readonly property real yTop: 0
    readonly property real yMid: hTop + g
    readonly property real yBot: hTop + g + hMid + g
    // Top band: a wide clock and (if present) a tall narrow bluetooth tile.
    readonly property real wClock: btShown ? Math.round(width * 0.64) : width
    readonly property real xBt: wClock + g
    readonly property real wBt: width - xBt
    // Middle band: three tiles, the last one filling the remainder.
    readonly property real wCpu: Math.round((width - 2 * g) * 0.32)
    readonly property real xMem: wCpu + g
    readonly property real xNet: wCpu + g + wCpu + g
    readonly property real wNet: width - xNet
    // Bottom band: volume + battery (volume fills the row when there's no battery).
    readonly property real wVol: batPresent ? Math.round((width - g) * 0.485) : width
    readonly property real xBat: wVol + g
    readonly property real wBat: width - xBat

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ----- The proud clock -----
    Tile {
        x: 0; y: dash.yTop
        width: dash.wClock; height: dash.hTop

        Column {
            anchors.centerIn: parent
            spacing: 2

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                width: dash.wClock - 2 * Theme.tilePad
                horizontalAlignment: Text.AlignHCenter
                text: Qt.formatDateTime(clock.date, "HH:mm")
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.clockBigSize
                font.bold: true
                fontSizeMode: Text.HorizontalFit
                minimumPixelSize: 30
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

    // ----- Bluetooth (top-right, tall) -----
    StatTile {
        id: btTile
        x: dash.xBt; y: dash.yTop
        width: dash.wBt; height: dash.hTop
        visible: dash.btShown
        icon: !BluetoothService.enabled ? Theme.icons.bluetoothOff
            : BluetoothService.connectedDevice ? Theme.icons.bluetoothOn
            :                                     Theme.icons.bluetooth
        label: "Bluetooth"
        accent: !BluetoothService.enabled ? Theme.overlay0
            : BluetoothService.connectedDevice ? Theme.blue : Theme.subtext0
        value: !BluetoothService.enabled ? "Off"
             : BluetoothService.connectedDevice
                 ? (BluetoothService.connectedCount > 1 ? BluetoothService.connectedCount + " devices"
                    : BluetoothService.connectedDevice.deviceName || BluetoothService.connectedDevice.name || "Connected")
             : "On"
        active: btPopup.isOpen
        onClicked: PopupManager.toggle(btPopup)
        BluetoothPopup { id: btPopup; anchorItem: btTile }
    }

    // ----- CPU -----
    StatTile {
        id: cpuTile
        x: 0; y: dash.yMid
        width: dash.wCpu; height: dash.hMid
        icon: Theme.icons.cpu
        label: "CPU"
        accent: Theme.loadColor(SysInfo.cpu)
        value: Math.round(SysInfo.cpu) + "%"
        fill: SysInfo.cpu / 100
        active: cpuPopup.isOpen
        onClicked: PopupManager.toggle(cpuPopup)
        CpuPopup { id: cpuPopup; anchorItem: cpuTile }
    }

    // ----- Memory -----
    StatTile {
        id: memTile
        x: dash.xMem; y: dash.yMid
        width: dash.wCpu; height: dash.hMid
        icon: Theme.icons.ram
        label: "Memory"
        accent: Theme.loadColor(SysInfo.mem)
        value: Math.round(SysInfo.mem) + "%"
        fill: SysInfo.mem / 100
        active: memPopup.isOpen
        onClicked: PopupManager.toggle(memPopup)
        MemPopup { id: memPopup; anchorItem: memTile }
    }

    // ----- Network -----
    StatTile {
        id: netTile
        x: dash.xNet; y: dash.yMid
        width: dash.wNet; height: dash.hMid
        icon: NetInfo.netState === "wifi" ? Theme.icons.wifi
            : NetInfo.netState === "eth"  ? Theme.icons.ethernet
            :                               Theme.icons.wifiOff
        label: "Network"
        accent: NetInfo.netState === "disconnected" ? Theme.red : Theme.green
        value: NetInfo.netState === "wifi" ? (NetInfo.ssid !== "" ? NetInfo.ssid : "Wi-Fi")
             : NetInfo.netState === "eth"  ? "Wired"
             :                               "Offline"
        fill: NetInfo.netState === "wifi" && NetInfo.signalPct > 0 ? NetInfo.signalPct / 100 : -1
        active: netPopup.isOpen
        onClicked: PopupManager.toggle(netPopup)
        NetworkPopup { id: netPopup; anchorItem: netTile }
    }

    // ----- Volume (bottom-left) -----
    StatTile {
        id: volTile
        x: 0; y: dash.yBot
        width: dash.wVol; height: dash.hBot
        icon: Theme.volumeIcon(AudioService.volume, AudioService.muted)
        label: "Volume"
        accent: AudioService.muted ? Theme.overlay0 : Theme.sky
        value: AudioService.muted ? "Muted" : Math.round(AudioService.volume * 100) + "%"
        fill: AudioService.muted ? 0 : AudioService.volume
        active: volPopup.isOpen
        onClicked: PopupManager.toggle(volPopup)
        onWheel: (w) => AudioService.setVolume(AudioService.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
        VolumePopup { id: volPopup; anchorItem: volTile }
    }

    // ----- Battery (bottom-right; only on machines that have one) -----
    StatTile {
        id: batTile
        x: dash.xBat; y: dash.yBot
        width: dash.wBat; height: dash.hBot
        visible: dash.batPresent
        icon: Theme.batteryIcon(dash.batPct, dash.charging)
        label: dash.charging ? "Battery — charging" : "Battery"
        accent: dash.batColor
        value: dash.batPct + "%"
        fill: dash.batPct / 100
        active: batPopup.isOpen
        onClicked: PopupManager.toggle(batPopup)
        BatteryPopup { id: batPopup; anchorItem: batTile }
    }
}
