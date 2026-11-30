import Quickshell
import Quickshell.Services.UPower
import QtQuick
import CatppuccinBar
import "../builtins"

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

    ClockTile     { x: 0;        y: dash.yTop; width: dash.wClock; height: dash.hTop }
    BluetoothTile { x: dash.xBt; y: dash.yTop; width: dash.wBt;    height: dash.hTop }
    CpuTile       { x: 0;         y: dash.yMid; width: dash.wCpu; height: dash.hMid }
    MemoryTile    { x: dash.xMem; y: dash.yMid; width: dash.wCpu; height: dash.hMid }
    NetworkTile   { x: dash.xNet; y: dash.yMid; width: dash.wNet; height: dash.hMid }
    VolumeTile    { x: 0;         y: dash.yBot; width: dash.wVol; height: dash.hBot }
    BatteryTile   { x: dash.xBat; y: dash.yBot; width: dash.wBat; height: dash.hBot }
}
