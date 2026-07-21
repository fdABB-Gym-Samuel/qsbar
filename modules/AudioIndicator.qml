import QtQuick
import "../config"
import "../components"

// Default sink volume. Scroll the pill to adjust, click for the controls popup.
// Reads/controls the shared AudioService; the popup is a shared component.
Pill {
    id: root

    accent: AudioService.muted ? Theme.overlay0 : Theme.sky
    labelColor: AudioService.muted ? Theme.subtext0 : Theme.text
    icon: Theme.volumeIcon(AudioService.volume, AudioService.muted)
    iconSize: AudioService.muted ? Theme.iconSizeBattery : Theme.iconSize  // muted glyph renders large — shrink it
    label: AudioService.muted ? "muted" : Math.round(AudioService.volume * 100) + "%"
    active: popup.isOpen

    onClicked: PopupManager.toggle(popup)
    onWheel: (w) => AudioService.setVolume(AudioService.volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))

    VolumePopup { id: popup; anchorItem: root }
}
