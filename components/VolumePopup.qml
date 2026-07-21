import QtQuick
import "../config"

// Volume detail popup: device name, draggable slider, mute, and output picker.
// Reads/controls the shared AudioService.
DetailPopup {
    id: popup
    contentWidth: 300
    title: "Volume"
    headerIcon: Theme.volumeIcon(AudioService.volume, AudioService.muted)
    headerColor: AudioService.muted ? Theme.overlay0 : Theme.sky

    function nodeIcon(n) {
        const s = AudioService.nodeName(n).toLowerCase();
        if (s.indexOf("headphone") >= 0 || s.indexOf("headset") >= 0) return Theme.icons.headphones;
        return Theme.icons.speaker;
    }

    Column {
        width: parent.width
        spacing: 10

        Text {
            width: parent.width
            text: AudioService.deviceName
            color: Theme.subtext1
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
        }

        Text {
            text: AudioService.muted ? "Muted" : Math.round(AudioService.volume * 100) + "%"
            color: AudioService.muted ? Theme.red : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeLarge
            font.bold: true
        }

        // Draggable volume slider with a knob.
        Item {
            id: slider
            width: parent.width
            height: 20
            readonly property real value: AudioService.volume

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
                    color: AudioService.muted ? Theme.overlay0 : Theme.sky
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
                border.color: AudioService.muted ? Theme.overlay0 : Theme.sky
            }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6          // generous hit area
                cursorShape: Qt.PointingHandCursor
                preventStealing: true
                function apply(mx) { AudioService.setVolume(mx / track.width); }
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
                    text: AudioService.muted ? Theme.icons.volOff : Theme.icons.volHigh
                    color: AudioService.muted ? Theme.red : Theme.sky
                    font.family: Theme.font
                    font.pixelSize: Theme.iconSize
                }
                Text {
                    text: AudioService.muted ? "Unmute" : "Mute"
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
                onClicked: AudioService.toggleMute()
            }
        }

        // ----- Output device picker -----
        Rectangle {
            visible: AudioService.sinks.length > 1
            width: parent.width
            height: 1
            color: Theme.surface0
        }

        Text {
            visible: AudioService.sinks.length > 1
            text: "Output device"
            color: Theme.subtext0
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.bold: true
        }

        Column {
            width: parent.width
            spacing: 1
            visible: AudioService.sinks.length > 1

            Repeater {
                model: AudioService.sinks

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool current:
                        AudioService.sink && modelData && AudioService.sink.id === modelData.id
                    width: parent.width
                    height: 32
                    radius: 8
                    color: sinkMa.containsMouse ? Theme.surface1 : "transparent"

                    Text {
                        id: sinkIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: popup.nodeIcon(modelData)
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
                        text: AudioService.nodeName(modelData)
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
                        onClicked: AudioService.selectSink(modelData)
                    }
                }
            }
        }
    }
}
