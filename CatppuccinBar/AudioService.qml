pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick

// Shared default-sink (volume) and default-source (mic) state + controls, kept
// live for the whole shell so the pills, tiles and popups all read one source.
Singleton {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property bool muted: audio ? audio.muted : false
    readonly property real volume: audio ? audio.volume : 0

    readonly property var source: Pipewire.defaultAudioSource
    readonly property var sourceAudio: source ? source.audio : null
    readonly property bool hasMic: source !== null
    readonly property bool micMuted: sourceAudio ? sourceAudio.muted : false
    readonly property real micVolume: sourceAudio ? sourceAudio.volume : 0

    // Real output devices (exclude application streams).
    readonly property var sinks: {
        const out = [];
        for (const n of Pipewire.nodes.values)
            if (n && n.isSink && !n.isStream) out.push(n);
        return out;
    }

    // Real input devices: audio nodes that aren't sinks or streams (cameras
    // have no audio; sink monitors aren't separate nodes).
    readonly property var sources: {
        const out = [];
        for (const n of Pipewire.nodes.values)
            if (n && !n.isSink && !n.isStream && n.audio) out.push(n);
        return out;
    }

    // Keep the defaults and every listed device bound/live.
    PwObjectTracker {
        objects: {
            const objs = root.sinks.concat(root.sources);
            for (const d of [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource])
                if (d && objs.indexOf(d) < 0) objs.push(d);
            return objs;
        }
    }

    function nodeName(n) {
        return n ? (n.description || n.nickname || n.name || "Output") : "No output";
    }
    readonly property string deviceName: nodeName(sink)
    readonly property string micName: source ? nodeName(source) : "No microphone"

    function setVolume(v) {
        if (audio) audio.volume = Math.max(0, Math.min(1, v));
    }
    function toggleMute() {
        if (audio) audio.muted = !audio.muted;
    }
    function selectSink(n) {
        if (n) Pipewire.preferredDefaultAudioSink = n;
    }
    function setMicVolume(v) {
        if (sourceAudio) sourceAudio.volume = Math.max(0, Math.min(1, v));
    }
    function toggleMicMute() {
        if (sourceAudio) sourceAudio.muted = !sourceAudio.muted;
    }
    function selectSource(n) {
        if (n) Pipewire.preferredDefaultAudioSource = n;
    }
}
