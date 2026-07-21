import Quickshell.Services.Pipewire
import QtQuick
import "../config"
import "../components"

// Default sink volume. Scroll the pill to adjust, click to open controls.
Pill {
    id: root

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var audio: sink ? sink.audio : null
    readonly property bool muted: audio ? audio.muted : false
    readonly property real volume: audio ? audio.volume : 0
    readonly property string deviceName: sink
        ? (sink.description || sink.nickname || sink.name || "Output") : "No output"

    function setVolume(v) {
        if (audio) audio.volume = Math.max(0, Math.min(1, v));
    }

    accent: muted ? Theme.overlay0 : Theme.sky
    labelColor: muted ? Theme.subtext0 : Theme.text
    icon: Theme.volumeIcon(volume, muted)
    label: muted ? "muted" : Math.round(volume * 100) + "%"
    active: popup.visible

    onClicked: popup.visible = !popup.visible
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

            Item {
                width: parent.width
                height: 18
                Meter {
                    id: vbar
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    implicitHeight: 8
                    value: root.volume
                    fill: root.muted ? Theme.overlay0 : Theme.sky
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onPressed: (e) => root.setVolume(e.x / width)
                    onPositionChanged: (e) => { if (pressed) root.setVolume(e.x / width); }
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
        }
    }
}
