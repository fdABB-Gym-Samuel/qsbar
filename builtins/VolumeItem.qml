import QtQuick
import CatppuccinBar

// Output volume in flap cells. Scroll to adjust, click for the controls popup.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.volumeIcon(AudioService.volume, AudioService.muted)
    label: AudioService.muted ? "off" : String(Math.round(AudioService.volume * 100))
    cells: 3
    tone: AudioService.muted ? "off" : "normal"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    onWheel: (w) => AudioService.setVolume(AudioService.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))

    VolumePopup { id: popup; anchorItem: root }
}
