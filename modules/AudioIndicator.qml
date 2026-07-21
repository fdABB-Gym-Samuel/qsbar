import Quickshell.Services.Pipewire
import QtQuick
import "../config"
import "../components"

// Default sink volume. Scroll to adjust, click to mute.
Pill {
    id: root

    // Keeps the sink's audio bindings live.
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property bool muted: audio ? audio.muted : false
    readonly property real volume: audio ? audio.volume : 0

    accent: muted ? Theme.overlay0 : Theme.sky
    labelColor: muted ? Theme.subtext0 : Theme.text
    icon: muted || volume <= 0.001 ? ""      // nf-fa-volume_off
        : volume < 0.5             ? ""      // nf-fa-volume_down
        :                            ""      // nf-fa-volume_up
    label: muted ? "muted" : Math.round(volume * 100) + "%"

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: if (root.audio) root.audio.muted = !root.audio.muted
        onWheel: (wheel) => {
            if (!root.audio) return;
            const step = 0.05;
            const dir = wheel.angleDelta.y > 0 ? 1 : -1;
            root.audio.volume = Math.max(0, Math.min(1, root.audio.volume + dir * step));
        }
    }
}
