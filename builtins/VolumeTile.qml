import QtQuick
import CatppuccinBar

// Volume tile; scroll to adjust, click for the controls popup.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.volumeIcon(AudioService.volume, AudioService.muted)
    label: "Volume"
    accent: AudioService.muted ? Theme.overlay0 : Theme.sky
    value: AudioService.muted ? "Muted" : Math.round(AudioService.volume * 100) + "%"
    fill: AudioService.muted ? 0 : AudioService.volume
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    onWheel: (w) => AudioService.setVolume(AudioService.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
    VolumePopup { id: popup; anchorItem: root }
}
