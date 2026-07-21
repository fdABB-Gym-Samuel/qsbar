pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// Shared default-sink audio state + controls, kept live for the whole shell so
// the bar pill, the dashboard tile, and the volume popup all read one source.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property bool muted: audio ? audio.muted : false
    readonly property real volume: audio ? audio.volume : 0

    // Real output devices (exclude application streams).
    readonly property var sinks: {
        const out = [];
        for (const n of Pipewire.nodes.values)
            if (n && n.isSink && !n.isStream) out.push(n);
        return out;
    }

    // Keep the default sink (for volume) and every listed sink bound/live.
    PwObjectTracker {
        objects: {
            const objs = root.sinks.slice();
            const d = Pipewire.defaultAudioSink;
            if (d && objs.indexOf(d) < 0) objs.push(d);
            return objs;
        }
    }

    function nodeName(n) {
        return n ? (n.description || n.nickname || n.name || "Output") : "No output";
    }
    readonly property string deviceName: nodeName(sink)

    function setVolume(v) {
        if (audio) audio.volume = Math.max(0, Math.min(1, v));
    }
    function toggleMute() {
        if (audio) audio.muted = !audio.muted;
    }
    function selectSink(n) {
        if (n) Pipewire.preferredDefaultAudioSink = n;
    }
}
