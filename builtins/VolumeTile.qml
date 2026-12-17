import QtQuick
import CatppuccinBar

// Output volume as a board row; scroll to adjust, click for the controls popup.
StatTile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.volumeIcon(AudioService.volume, AudioService.muted)
    label: "Volume"
    value: AudioService.muted ? "off" : Math.round(AudioService.volume * 100) + "%"
    tone: AudioService.muted ? "off" : "normal"
    status: AudioService.muted ? "muted" : AudioService.sink ? "playing" : "no output"
    fill: AudioService.muted ? -1 : AudioService.volume
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    onWheel: (w) => AudioService.setVolume(AudioService.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))
    VolumePopup { id: popup; anchorItem: root }
}
