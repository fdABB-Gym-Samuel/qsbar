import QtQuick
import CatppuccinBar

// Microphone (default source) tile; scroll to adjust, click for the controls popup.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.micIcon(AudioService.micMuted || !AudioService.hasMic)
    label: "Microphone"
    accent: AudioService.micMuted || !AudioService.hasMic ? Theme.overlay0 : Theme.mauve
    value: !AudioService.hasMic ? "None"
        : AudioService.micMuted ? "Muted" : Math.round(AudioService.micVolume * 100) + "%"
    fill: AudioService.micMuted ? 0 : AudioService.micVolume
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    onWheel: (w) => AudioService.setMicVolume(AudioService.micVolume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
    VolumePopup { id: popup; anchorItem: root; input: true }
}
