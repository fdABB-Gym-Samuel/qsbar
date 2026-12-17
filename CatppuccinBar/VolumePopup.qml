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
    readonly property bool present: current !== null
    readonly property string tone: !present ? "off" : muted ? (input ? "attention" : "off") : "normal"

    function setLevel(v) { if (input) AudioService.setMicVolume(v); else AudioService.setVolume(v); }
    function toggleMute() { if (input) AudioService.toggleMicMute(); else AudioService.toggleMute(); }
    function select(n) { if (input) AudioService.selectSource(n); else AudioService.selectSink(n); }

    title: input ? "Microphone" : "Volume"
    headerIcon: input ? Theme.micIcon(muted) : Theme.volumeIcon(level, muted)
    headerColor: Theme.toneColor(tone)

    function nodeIcon(n) {
        if (input) return Theme.icons.mic;
        const s = AudioService.nodeName(n).toLowerCase();
        if (s.indexOf("headphone") >= 0 || s.indexOf("headset") >= 0) return Theme.icons.headphones;
        return Theme.icons.speaker;
    }

    Column {
        width: parent.width
        spacing: 10

        Caption {
            width: parent.width
            text: popup.input ? AudioService.micName : AudioService.deviceName
            elide: Text.ElideRight
        }

        // The level in big flap cells; a muted mic is amber, muted output grey.
        FlapText {
            text: !popup.present ? "none" : popup.muted ? "off" : Math.round(popup.level * 100) + "%"
            cells: 4
            alignRight: true
            dims: Theme.flapPopup
            ink: Theme.toneColor(popup.tone)
        }

        BoardSlider {
            width: parent.width
            value: popup.level
            tone: popup.muted || !popup.present ? "off" : "normal"
            enabled: popup.present
            onMoved: (v) => popup.setLevel(v)
        }

        BoardButton {
            width: parent.width
            text: popup.muted ? "Unmute" : "Mute"
            icon: popup.input ? Theme.micIcon(!popup.muted) : popup.muted ? Theme.icons.volHigh : Theme.icons.volOff
            tone: popup.muted && popup.input ? "attention" : "normal"
            enabled: popup.present
            onClicked: popup.toggleMute()
        }

        // ----- Device picker -----
        Rectangle {
            visible: popup.devices.length > 1
            width: parent.width
            height: 1
            color: Theme.rule
        }

        Caption {
            visible: popup.devices.length > 1
            text: popup.input ? "Input device" : "Output device"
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
                    radius: Theme.cellRadius
                    color: sinkMa.containsMouse ? Theme.rule : "transparent"

                    Text {
                        id: sinkIcon
                        anchors.left: parent.left
                        anchors.leftMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        text: popup.nodeIcon(modelData)
                        color: current ? Theme.letter : Theme.caption
                        font.family: Theme.iconFont
                        font.pixelSize: Theme.iconSize - 4
                    }
                    Text {
                        anchors.left: sinkIcon.right
                        anchors.leftMargin: 9
                        anchors.right: sinkCheck.left
                        anchors.rightMargin: 6
                        anchors.verticalCenter: parent.verticalCenter
                        text: AudioService.nodeName(modelData)
                        color: current ? Theme.letter : Theme.subtext0
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        font.weight: current ? Font.DemiBold : Font.Normal
                        elide: Text.ElideRight
                    }
                    Text {
                        id: sinkCheck
                        anchors.right: parent.right
                        anchors.rightMargin: 9
                        anchors.verticalCenter: parent.verticalCenter
                        visible: current
                        text: Theme.icons.check
                        color: Theme.letter
                        font.family: Theme.iconFont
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
