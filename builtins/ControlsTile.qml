import QtQuick
import CatppuccinBar

// Quick settings: Wi-Fi, Bluetooth, microphone and speakers as split toggles
// (click switches; the › corner or a right-click opens the full popup with
// devices; Wi-Fi always opens its popup), then the volume slider.
// A muted mic lights amber; anything switched off prints grey.
Tile {
    id: root

    // Tile contract: assigned by the bar's loader (see README, "Writing a plugin").
    property var settings: ({})
    property var screen: null
    property bool expanded: false
    property string pluginId: ""

    clip: true

    // One split toggle: the body switches (or opens the popup when there is
    // nothing to switch); the › corner, or a right-click, opens the details.
    component Toggle: Rectangle {
        id: tog
        property string icon: ""
        property string text: ""
        property string tone: "normal"
        property var popup: null
        property bool switchable: true
        signal clicked()
        readonly property color ink: Theme.toneColor(tone)
        readonly property bool open: popup !== null && popup.isOpen

        function details() { if (popup) PopupManager.toggle(popup); }

        height: 76
        radius: Theme.cellRadius
        color: body.containsMouse && enabled ? Theme.rule : "transparent"
        border.width: 1
        border.color: open ? Theme.letter : Theme.rule
        Behavior on color { ColorAnimation { duration: Theme.anim } }

        Text {
            x: 12; y: 12
            text: tog.icon
            color: tog.tone === "normal" ? Theme.subtext0 : tog.ink
            font.family: Theme.iconFont
            font.pixelSize: 22
        }
        Caption {
            x: 12
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 10
            width: parent.width - 20
            elide: Text.ElideRight
            text: tog.text
            color: tog.ink
            font.pixelSize: 13
        }
        MouseArea {
            id: body
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: (m) => {
                if (m.button === Qt.RightButton || !tog.switchable || !tog.enabled) tog.details();
                else tog.clicked();
            }
        }
        // The details corner: always reachable, even when the switch is not.
        Rectangle {
            visible: tog.popup !== null
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 4
            width: 28
            height: 28
            radius: Theme.cellRadius
            color: more.containsMouse || tog.open ? Theme.rule : "transparent"
            Text {
                anchors.centerIn: parent
                text: Theme.icons.chevron
                color: more.containsMouse || tog.open ? Theme.letter : Theme.caption
                font.family: Theme.iconFont
                font.pixelSize: 18
            }
            MouseArea {
                id: more
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: tog.details()
            }
        }
    }

    Caption {
        id: head
        x: Theme.tilePad
        y: Theme.tilePad
        text: "quick settings"
    }

    Row {
        id: toggles
        x: Theme.tilePad
        anchors.top: head.bottom
        anchors.topMargin: 12
        spacing: 8
        readonly property real each: (root.width - 2 * Theme.tilePad - 3 * spacing) / 4

        Toggle {
            id: wifi
            width: toggles.each
            icon: NetInfo.netState === "wifi" ? Theme.icons.wifi : NetInfo.netState === "eth" ? Theme.icons.ethernet : Theme.icons.wifiOff
            text: NetInfo.netState === "wifi" ? (NetInfo.ssid || "wi-fi") : NetInfo.netState === "eth" ? "wired" : "offline"
            tone: NetInfo.netState === "disconnected" ? "alarm" : NetInfo.captivePortal ? "attention" : "normal"
            popup: netPopup
            switchable: false
            NetworkPopup { id: netPopup; anchorItem: wifi }
        }
        Toggle {
            id: bt
            width: toggles.each
            popup: btPopup
            icon: !BluetoothService.enabled ? Theme.icons.bluetoothOff
                : BluetoothService.connectedDevice ? Theme.icons.bluetoothOn : Theme.icons.bluetooth
            text: !BluetoothService.available ? "none" : !BluetoothService.enabled ? "off"
                : BluetoothService.connectedDevice ? (BluetoothService.connectedDevice.deviceName || "on") : "on"
            tone: BluetoothService.available && BluetoothService.enabled ? "normal" : "off"
            switchable: BluetoothService.available
            onClicked: BluetoothService.setEnabled(!BluetoothService.enabled)
            BluetoothPopup { id: btPopup; anchorItem: bt }
        }
        Toggle {
            id: mic
            width: toggles.each
            popup: micPopup
            switchable: AudioService.hasMic
            icon: Theme.micIcon(AudioService.micMuted || !AudioService.hasMic)
            text: !AudioService.hasMic ? "none" : AudioService.micMuted ? "muted" : "live"
            tone: !AudioService.hasMic ? "off" : AudioService.micMuted ? "attention" : "normal"
            onClicked: AudioService.toggleMicMute()
            VolumePopup { id: micPopup; anchorItem: mic; input: true }
        }
        Toggle {
            id: spk
            width: toggles.each
            popup: spkPopup
            switchable: AudioService.sink !== null
            icon: Theme.volumeIcon(AudioService.volume, AudioService.muted || AudioService.sink === null)
            text: AudioService.sink === null ? "none" : AudioService.muted ? "muted" : "speakers"
            tone: AudioService.sink === null || AudioService.muted ? "off" : "normal"
            onClicked: AudioService.toggleMute()
            VolumePopup { id: spkPopup; anchorItem: spk }
        }
    }

    Row {
        x: Theme.tilePad
        anchors.top: toggles.bottom
        anchors.topMargin: 16
        spacing: 12
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.volumeIcon(AudioService.volume, AudioService.muted)
            color: Theme.subtext0
            font.family: Theme.iconFont
            font.pixelSize: 22
        }
        BoardSlider {
            anchors.verticalCenter: parent.verticalCenter
            width: root.width - 2 * Theme.tilePad - 34 - volFlaps.width - 24
            value: AudioService.volume
            tone: AudioService.muted || AudioService.sink === null ? "off" : "normal"
            enabled: AudioService.sink !== null
            onMoved: (v) => AudioService.setVolume(v)
        }
        FlapText {
            id: volFlaps
            anchors.verticalCenter: parent.verticalCenter
            text: AudioService.sink === null ? "–" : AudioService.muted ? "off" : String(Math.round(AudioService.volume * 100))
            cells: 3
            alignRight: true
            dims: Theme.flapRow
            ink: Theme.toneColor(AudioService.sink === null || AudioService.muted ? "off" : "normal")
        }
    }
}
