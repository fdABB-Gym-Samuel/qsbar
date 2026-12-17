import QtQuick
import CatppuccinBar

// Microphone level in flap cells; a muted mic is the amber cell (you may be
// talking into it). Scroll to adjust, click for the controls popup.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    icon: Theme.micIcon(AudioService.micMuted || !AudioService.hasMic)
    label: !AudioService.hasMic ? "none" : AudioService.micMuted ? "off" : String(Math.round(AudioService.micVolume * 100))
    cells: 3
    tone: !AudioService.hasMic ? "off" : AudioService.micMuted ? "attention" : "normal"
    active: popup.isOpen
    onClicked: PopupManager.toggle(popup)
    onWheel: (w) => AudioService.setMicVolume(AudioService.micVolume + (w.angleDelta.y > 0 ? 0.05 : -0.05))

    VolumePopup { id: popup; anchorItem: root; input: true }
}
