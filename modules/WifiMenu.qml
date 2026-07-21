import Quickshell.Io
import QtQuick
import "../config"

// Wi-Fi management via nmcli: toggle radio, scan/list networks, connect
// (prompting for a password when a secured network needs one).
Column {
    id: wifi
    spacing: 9

    property bool active: false           // popup open → poll/scan
    property bool nmAvailable: true
    property bool wifiEnabled: true
    property var networks: []             // [{ssid, signal, security, active}]
    property string status: ""
    property string connectingSsid: ""
    property string pendingSsid: ""       // secured network awaiting a password
    readonly property bool needsPassword: pendingSsid !== ""

    property string _connectSecurity: ""
    property bool _connectHadPassword: false

    function _unesc(s) { return s.replace(/\\:/g, ":").replace(/\\\\/g, "\\"); }

    function _parseList(txt) {
        const nets = [];
        const seen = ({});
        for (const line of txt.trim().split("\n")) {
            if (!line) continue;
            // fields: ACTIVE:SIGNAL:SECURITY:SSID — only SSID can contain (escaped) colons
            const i1 = line.indexOf(":");
            const i2 = line.indexOf(":", i1 + 1);
            const i3 = line.indexOf(":", i2 + 1);
            if (i1 < 0 || i2 < 0 || i3 < 0) continue;
            const active = line.slice(0, i1) === "yes";
            const signal = parseInt(line.slice(i1 + 1, i2)) || 0;
            const security = wifi._unesc(line.slice(i2 + 1, i3));
            const ssid = wifi._unesc(line.slice(i3 + 1));
            if (!ssid) continue;
            if (seen[ssid] !== undefined) {
                if (active || signal > nets[seen[ssid]].signal)
                    nets[seen[ssid]] = { ssid, signal, security, active };
            } else {
                seen[ssid] = nets.length;
                nets.push({ ssid, signal, security, active });
            }
        }
        nets.sort((a, b) => (b.active ? 1 : 0) - (a.active ? 1 : 0) || b.signal - a.signal);
        wifi.networks = nets;
    }

    function refresh() {
        radioProc.running = true;
        listProc.running = true;
    }

    function connect(net, password) {
        wifi.connectingSsid = net.ssid;
        wifi._connectSecurity = net.security;
        wifi._connectHadPassword = !!(password && password.length > 0);
        wifi.status = "Connecting to " + net.ssid + "…";
        let cmd = ["nmcli", "device", "wifi", "connect", net.ssid];
        if (wifi._connectHadPassword) cmd = cmd.concat(["password", password]);
        connectProc.command = cmd;
        connectProc.running = true;
    }

    function toggleWifi() {
        toggleProc.command = ["nmcli", "radio", "wifi", wifi.wifiEnabled ? "off" : "on"];
        toggleProc.running = true;
    }

    function disconnect(ssid) {
        discProc.command = ["nmcli", "connection", "down", "id", ssid];
        discProc.running = true;
        wifi.status = "Disconnecting…";
    }

    onActiveChanged: if (active) refresh()

    // ---- nmcli processes ----
    Process {
        id: radioProc
        command: ["nmcli", "-t", "-f", "WIFI", "radio"]
        stdout: StdioCollector { id: radioC; onStreamFinished: wifi.wifiEnabled = radioC.text.trim().startsWith("enabled") }
        onExited: (code) => { if (code !== 0) wifi.nmAvailable = false; }
    }
    Process {
        id: listProc
        command: ["nmcli", "-t", "-f", "ACTIVE,SIGNAL,SECURITY,SSID", "device", "wifi", "list"]
        stdout: StdioCollector { id: listC; onStreamFinished: wifi._parseList(listC.text) }
    }
    Process {
        id: connectProc
        stdout: StdioCollector { id: connOut }
        stderr: StdioCollector { id: connErr }
        onExited: (code) => {
            if (code === 0) {
                wifi.status = "Connected to " + wifi.connectingSsid;
                wifi.pendingSsid = "";
                wifi.connectingSsid = "";
                wifi.refresh();
            } else if (wifi._connectSecurity !== "" && !wifi._connectHadPassword) {
                wifi.pendingSsid = wifi.connectingSsid;     // needs a password
                wifi.status = "Password required for " + wifi.connectingSsid;
            } else {
                const err = connErr.text.trim().split("\n").pop();
                wifi.status = "Failed: " + (err || "could not connect");
            }
        }
    }
    Process { id: toggleProc; onExited: (code) => wifi.refresh() }
    Process { id: discProc; onExited: (code) => wifi.refresh() }

    // periodic rescan while the popup is open
    Timer {
        interval: 8000
        running: wifi.active && wifi.wifiEnabled && wifi.nmAvailable
        repeat: true
        triggeredOnStart: true
        onTriggered: listProc.running = true
    }

    // ================= UI =================

    // Wi-Fi toggle
    Item {
        width: parent.width
        height: 26
        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "Wi-Fi"
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            font.bold: true
        }
        Text {
            anchors.right: sw.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.icons.refresh
            color: refreshMa.containsMouse ? Theme.blue : Theme.subtext0
            font.family: Theme.font
            font.pixelSize: Theme.iconSize - 2
            visible: wifi.wifiEnabled && wifi.nmAvailable
            MouseArea { id: refreshMa; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: wifi.refresh() }
        }
        Rectangle {
            id: sw
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 40; height: 22; radius: 11
            color: wifi.wifiEnabled ? Theme.green : Theme.surface2
            Behavior on color { ColorAnimation { duration: Theme.anim } }
            Rectangle {
                width: 16; height: 16; radius: 8
                anchors.verticalCenter: parent.verticalCenter
                x: wifi.wifiEnabled ? parent.width - width - 3 : 3
                color: Theme.crust
                Behavior on x { NumberAnimation { duration: Theme.anim; easing.type: Easing.OutCubic } }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: wifi.toggleWifi() }
        }
    }

    Text {
        width: parent.width
        visible: !wifi.nmAvailable
        text: "NetworkManager (nmcli) not available."
        color: Theme.red
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        wrapMode: Text.WordWrap
    }

    Text {
        width: parent.width
        visible: wifi.status !== "" && wifi.nmAvailable
        text: wifi.status
        color: wifi.status.startsWith("Failed") ? Theme.red
             : wifi.status.startsWith("Connected") ? Theme.green : Theme.subtext1
        font.family: Theme.font
        font.pixelSize: Theme.fontSizeSmall
        wrapMode: Text.WordWrap
    }

    // Network list
    ListView {
        id: list
        width: parent.width
        height: Math.min(contentHeight, 216)
        visible: wifi.wifiEnabled && wifi.nmAvailable && !wifi.needsPassword
        clip: true
        spacing: 1
        model: wifi.networks
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: 34
            radius: 8
            color: rowMa.containsMouse ? Theme.surface1 : "transparent"

            Text {
                id: sig
                anchors.left: parent.left
                anchors.leftMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.wifiStrengthIcon(modelData.signal)
                color: modelData.active ? Theme.green
                     : modelData.signal > 55 ? Theme.text
                     : modelData.signal > 30 ? Theme.subtext0 : Theme.overlay0
                font.family: Theme.font
                font.pixelSize: Theme.iconSize
            }
            Text {
                anchors.left: sig.right
                anchors.leftMargin: 9
                anchors.right: badges.left
                anchors.rightMargin: 6
                anchors.verticalCenter: parent.verticalCenter
                text: modelData.ssid
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                font.bold: modelData.active
                elide: Text.ElideRight
            }
            Row {
                id: badges
                anchors.right: parent.right
                anchors.rightMargin: 9
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6
                Text {
                    visible: modelData.security !== ""
                    text: Theme.icons.lock
                    color: Theme.subtext0
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    visible: modelData.active
                    text: Theme.icons.check
                    color: Theme.green
                    font.family: Theme.font
                    font.pixelSize: Theme.iconSize - 2
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            MouseArea {
                id: rowMa
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (modelData.active) wifi.disconnect(modelData.ssid);
                    else wifi.connect(modelData, "");
                }
            }
        }
    }

    // Password prompt
    Column {
        width: parent.width
        spacing: 8
        visible: wifi.needsPassword

        Text {
            width: parent.width
            text: "Password for " + wifi.pendingSsid
            color: Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
        }
        Rectangle {
            width: parent.width
            height: 34
            radius: 9
            color: Theme.surface0
            border.width: 1
            border.color: pwInput.activeFocus ? Theme.blue : Theme.surface1
            TextInput {
                id: pwInput
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSizeSmall
                selectionColor: Theme.blue
                clip: true
                onAccepted: if (text.length > 0) wifi.connect({ ssid: wifi.pendingSsid, security: "secured" }, text)
            }
        }
        Row {
            width: parent.width
            spacing: 8
            Rectangle {
                width: (parent.width - 8) / 2
                height: 30
                radius: 8
                color: connMa.containsMouse ? Theme.blue : Theme.surface1
                Text {
                    anchors.centerIn: parent
                    text: "Connect"
                    color: connMa.containsMouse ? Theme.crust : Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: true
                }
                MouseArea {
                    id: connMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (pwInput.text.length > 0) wifi.connect({ ssid: wifi.pendingSsid, security: "secured" }, pwInput.text)
                }
            }
            Rectangle {
                width: (parent.width - 8) / 2
                height: 30
                radius: 8
                color: cancMa.containsMouse ? Theme.surface2 : Theme.surface1
                Text {
                    anchors.centerIn: parent
                    text: "Cancel"
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                }
                MouseArea {
                    id: cancMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { wifi.pendingSsid = ""; wifi.status = ""; pwInput.text = ""; }
                }
            }
        }
    }

    onNeedsPasswordChanged: {
        if (needsPassword) { pwInput.text = ""; pwInput.forceActiveFocus(); }
    }
}
