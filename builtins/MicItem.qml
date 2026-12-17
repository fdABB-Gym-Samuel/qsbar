import QtQuick
import CatppuccinBar

// Default source (microphone) volume. Scroll the pill to adjust, click for the
// controls popup. Reads/controls the shared AudioService.
Pill {
    id: root

    // Item contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    readonly property bool off: AudioService.micMuted || !AudioService.hasMic

    accent: off ? Theme.overlay0 : Theme.mauve
    labelColor: off ? Theme.subtext0 : Theme.text
    icon: Theme.micIcon(off)
    label: !AudioService.hasMic ? "none"
        : AudioService.micMuted ? "muted" : Math.round(AudioService.micVolume * 100) + "%"
    active: popup.isOpen

    onClicked: PopupManager.toggle(popup)
    onWheel: (w) => AudioService.setMicVolume(AudioService.micVolume + (w.angleDelta.y > 0 ? 0.05 : -0.05))

    VolumePopup { id: popup; anchorItem: root; input: true }
}
