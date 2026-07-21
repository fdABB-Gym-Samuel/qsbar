import Quickshell.Services.UPower
import QtQuick
import "../config"
import "../components"

// Battery level from UPower. Hidden entirely on machines without a battery.
Pill {
    id: root

    readonly property var bat: UPower.displayDevice
    readonly property bool present: bat && bat.isLaptopBattery
    readonly property int pct: bat ? Math.round(bat.percentage) : 0
    readonly property bool charging: bat && bat.state === UPowerDeviceState.Charging

    visible: present

    accent: charging   ? Theme.green
          : pct <= 15  ? Theme.red
          : pct <= 30  ? Theme.peach
          :              Theme.green
    label: pct + "%"
    icon: charging  ? ""     // nf-fa-bolt
        : pct >= 90 ? ""     // battery-full
        : pct >= 65 ? ""     // battery-three-quarters
        : pct >= 40 ? ""     // battery-half
        : pct >= 15 ? ""     // battery-quarter
        :             ""     // battery-empty
}
