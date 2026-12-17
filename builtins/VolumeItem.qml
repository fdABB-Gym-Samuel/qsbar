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
    onWheel: (w) => { const n = steps.take(w); if (n) AudioService.setVolume(AudioService.volume + 0.05 * n); }
    WheelSteps { id: steps }

    VolumePopup { id: popup; anchorItem: root }
}
