import QtQuick
import CatppuccinBar

// Microphone as a board row; scroll to adjust, click for the controls popup.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.micIcon(AudioService.micMuted || !AudioService.hasMic)
    label: "Microphone"
    value: !AudioService.hasMic ? "none" : AudioService.micMuted ? "off" : Math.round(AudioService.micVolume * 100) + "%"
    tone: !AudioService.hasMic ? "off" : AudioService.micMuted ? "attention" : "normal"
    status: !AudioService.hasMic ? "no input" : AudioService.micMuted ? "muted" : "live"
    fill: AudioService.micMuted || !AudioService.hasMic ? -1 : AudioService.micVolume
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    onWheel: (w) => { const n = steps.take(w); if (n) AudioService.setMicVolume(AudioService.micVolume + 0.05 * n); }
    WheelSteps { id: steps }
    VolumePopup { id: popup; anchorItem: root; input: true }
}
