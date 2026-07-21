import Quickshell.Services.Pipewire
import QtQuick
import "../config"
import "../components"

// Default sink volume. Scroll the pill to adjust, click to open controls.
Pill {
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

    function nodeIcon(n) {
        const s = (nodeName(n)).toLowerCase();
        if (s.indexOf("headphone") >= 0 || s.indexOf("headset") >= 0) return Theme.icons.headphones;
        return Theme.icons.speaker;
    }

    function setVolume(v) {
        if (audio) audio.volume = Math.max(0, Math.min(1, v));
    }

    function selectSink(n) {
        if (n) Pipewire.preferredDefaultAudioSink = n;
    }

    accent: muted ? Theme.overlay0 : Theme.sky
    labelColor: muted ? Theme.subtext0 : Theme.text
    icon: Theme.volumeIcon(volume, muted)
    label: muted ? "muted" : Math.round(volume * 100) + "%"
    active: popup.isOpen

    onClicked: PopupManager.toggle(popup)
    onWheel: (w) => setVolume(volume + (w.angleDelta.y > 0 ? 0.05 : -0.05))

    DetailPopup {
        id: popup
        anchorItem: root
        contentWidth: 300
        title: "Volume"
        headerIcon: Theme.volumeIcon(root.volume, root.muted)
        headerColor: root.muted ? Theme.overlay0 : Theme.sky

        Column {
            width: parent.width
            spacing: 10

            Text {
                width: parent.width
                text: root.deviceName
                color: Theme.subtext1
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                elide: Text.ElideRight
            }

            Text {
                text: root.muted ? "Muted" : Math.round(root.volume * 100) + "%"
                color: root.muted ? Theme.red : Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeLarge
                font.bold: true
            }

            // Draggable volume slider with a knob.
            Item {
                id: slider
                width: parent.width
                height: 20
                readonly property real value: root.volume

                Rectangle {
                    id: track
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 8
                    radius: 4
                    color: Theme.surface0

                    Rectangle {
                        width: slider.value * track.width
                        height: parent.height
                        radius: 4
                        color: root.muted ? Theme.overlay0 : Theme.sky
                    }
                }

                Rectangle {
                    id: knob
                    width: 16
                    height: 16
                    radius: 8
                    y: (slider.height - height) / 2
                    x: Math.max(0, Math.min(track.width - width, slider.value * track.width - width / 2))
                    color: Theme.text
                    border.width: 2
                    border.color: root.muted ? Theme.overlay0 : Theme.sky
                }

                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6          // generous hit area
                    cursorShape: Qt.PointingHandCursor
                    preventStealing: true
                    function apply(mx) { root.setVolume(mx / track.width); }
                    onPressed: (e) => apply(e.x)
                    onPositionChanged: (e) => { if (pressed) apply(e.x); }
                }
            }

            Rectangle {
                width: parent.width
                height: 32
                radius: 9
                color: muteMa.containsMouse ? Theme.surface1 : Theme.surface0
                Behavior on color { ColorAnimation { duration: Theme.anim } }

                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Text {
                        text: root.muted ? Theme.icons.volOff : Theme.icons.volHigh
                        color: root.muted ? Theme.red : Theme.sky
                        font.family: Theme.font
                        font.pixelSize: Theme.iconSize
                    }
                    Text {
                        text: root.muted ? "Unmute" : "Mute"
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                MouseArea {
                    id: muteMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.audio) root.audio.muted = !root.audio.muted
                }
            }

            // ----- Output device picker -----
            Rectangle {
                visible: root.sinks.length > 1
                width: parent.width
                height: 1
                color: Theme.surface0
            }

            Text {
                visible: root.sinks.length > 1
                text: "Output device"
                color: Theme.subtext0
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                font.bold: true
            }

            Column {
                width: parent.width
                spacing: 1
                visible: root.sinks.length > 1

                Repeater {
                    model: root.sinks

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool current:
                            root.sink && modelData && root.sink.id === modelData.id
                        width: parent.width
                        height: 32
                        radius: 8
                        color: sinkMa.containsMouse ? Theme.surface1 : "transparent"

                        Text {
                            id: sinkIcon
                            anchors.left: parent.left
                            anchors.leftMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.nodeIcon(modelData)
                            color: current ? Theme.sky : Theme.subtext0
                            font.family: Theme.font
                            font.pixelSize: Theme.iconSize - 4
                        }
                        Text {
                            anchors.left: sinkIcon.right
                            anchors.leftMargin: 9
                            anchors.right: sinkCheck.left
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.nodeName(modelData)
                            color: Theme.text
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall
                            font.bold: current
                            elide: Text.ElideRight
                        }
                        Text {
                            id: sinkCheck
                            anchors.right: parent.right
                            anchors.rightMargin: 9
                            anchors.verticalCenter: parent.verticalCenter
                            visible: current
                            text: Theme.icons.check
                            color: Theme.sky
                            font.family: Theme.font
                            font.pixelSize: Theme.iconSize - 2
                        }
                        MouseArea {
                            id: sinkMa
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectSink(modelData)
                        }
                    }
                }
            }
        }
    }
}
