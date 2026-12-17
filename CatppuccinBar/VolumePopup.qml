import QtQuick

// Volume detail popup: device name, draggable slider, mute, and device picker.
// `input: true` makes it the microphone popup (default source instead of sink).
// Reads/controls the shared AudioService.
DetailPopup {
    id: popup
    contentWidth: 300

    property bool input: false

    readonly property bool muted: input ? AudioService.micMuted : AudioService.muted
    readonly property real level: input ? AudioService.micVolume : AudioService.volume
    readonly property var current: input ? AudioService.source : AudioService.sink
    readonly property var devices: input ? AudioService.sources : AudioService.sinks
    readonly property color accent: input ? Theme.mauve : Theme.sky

    function setLevel(v) { if (input) AudioService.setMicVolume(v); else AudioService.setVolume(v); }
    function toggleMute() { if (input) AudioService.toggleMicMute(); else AudioService.toggleMute(); }
    function select(n) { if (input) AudioService.selectSource(n); else AudioService.selectSink(n); }

    title: input ? "Microphone" : "Volume"
    headerIcon: input ? Theme.micIcon(muted) : Theme.volumeIcon(level, muted)
    headerColor: muted ? Theme.overlay0 : accent

    function nodeIcon(n) {
        if (input) return Theme.icons.mic;
        const s = AudioService.nodeName(n).toLowerCase();
        if (s.indexOf("headphone") >= 0 || s.indexOf("headset") >= 0) return Theme.icons.headphones;
        return Theme.icons.speaker;
    }

    Column {
        width: parent.width
        spacing: 10

        Text {
            width: parent.width
            text: popup.input ? AudioService.micName : AudioService.deviceName
            color: Theme.subtext1
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
        }

        Text {
            text: popup.muted ? "Muted" : Math.round(popup.level * 100) + "%"
            color: popup.muted ? Theme.red : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeLarge
            font.bold: true
        }

        // Draggable volume slider with a knob.
        Item {
            id: slider
            width: parent.width
            height: 20
            readonly property real value: popup.level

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
                    color: popup.muted ? Theme.overlay0 : popup.accent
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
                border.color: popup.muted ? Theme.overlay0 : popup.accent
            }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -6          // generous hit area
                cursorShape: Qt.PointingHandCursor
                preventStealing: true
                function apply(mx) { popup.setLevel(mx / track.width); }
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
                    text: popup.input ? Theme.micIcon(popup.muted)
                        : popup.muted ? Theme.icons.volOff : Theme.icons.volHigh
                    color: popup.muted ? Theme.red : popup.accent
                    font.family: Theme.font
                    font.pixelSize: Theme.iconSize
                }
                Text {
                    text: popup.muted ? "Unmute" : "Mute"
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
                onClicked: popup.toggleMute()
            }
        }

        // ----- Device picker -----
        Rectangle {
            visible: popup.devices.length > 1
            width: parent.width
            height: 1
            color: Theme.surface0
        }

        Text {
            visible: popup.devices.length > 1
            text: popup.input ? "Input device" : "Output device"
            color: Theme.subtext0
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.bold: true
        }

        Column {
            width: parent.width
            spacing: 1
            visible: popup.devices.length > 1

            Repeater {
                model: popup.devices

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool current:
                        popup.current && modelData && popup.current.id === modelData.id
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
                        color: current ? popup.accent : Theme.subtext0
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
                        color: popup.accent
                        font.family: Theme.font
                        font.pixelSize: Theme.iconSize - 2
                    }
                    MouseArea {
                        id: sinkMa
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: popup.select(modelData)
                    }
                }
            }
        }
    }
}
