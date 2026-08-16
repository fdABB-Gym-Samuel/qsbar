import Quickshell
import Quickshell.Io
import QtQuick
import "../config"
import "../components"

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
    property string pendingSsid: ""       // network awaiting credentials
    property bool pendingIsEnterprise: false  // 802.1X → also needs a username
    readonly property bool needsPassword: pendingSsid !== ""

    property string _connectSecurity: ""
    property bool _connectHadPassword: false

    function _unesc(s) { return s.replace(/\\:/g, ":").replace(/\\\\/g, "\\"); }

    // 802.1X / WPA-Enterprise (eduroam, campus/corporate) — needs an identity,
    // not just a pre-shared key. nmcli's `device wifi connect` can't express that,
    // so these go through a dedicated profile-creation path.
    function _isEnterprise(security) { return (security || "").indexOf("802.1X") >= 0; }

    // Create-or-update a PEAP/MSCHAPv2 enterprise profile, then bring it up.
    // Covers the common eduroam / WPA-Enterprise case (identity + password).
    // Institutions demanding a specific EAP method or CA pinning still need a
    // hand-built profile — this handles the majority. $1 ssid, $2 user, $3 pass.
    readonly property string _enterpriseScript: `
ssid="$1"; user="$2"; pass="$3"
if nmcli -t -f NAME connection show 2>/dev/null | grep -Fxq "$ssid"; then
  nmcli connection modify "$ssid" \\
    802-1x.eap peap 802-1x.phase2-auth mschapv2 \\
    802-1x.identity "$user" 802-1x.password "$pass" || exit 1
else
  nmcli connection add type wifi con-name "$ssid" ssid "$ssid" \\
    wifi-sec.key-mgmt wpa-eap \\
    802-1x.eap peap 802-1x.phase2-auth mschapv2 \\
    802-1x.identity "$user" 802-1x.password "$pass" || exit 1
fi
exec nmcli connection up "$ssid"
`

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

    // List networks. `force` requests a fresh hardware rescan and waits for it
    // (used on open / the refresh button); otherwise nmcli rescans only when its
    // cache is stale ("auto"), which avoids fighting NetworkManager's rate limit
    // on the periodic poll. Plain `wifi list` — the old behaviour — never triggers
    // a scan, so new/changed networks only appeared after a radio off/on cycle.
    function scanList(force) {
        listProc.command = ["nmcli", "-t", "-f", "ACTIVE,SIGNAL,SECURITY,SSID",
                            "device", "wifi", "list", "--rescan", force ? "yes" : "auto"];
        listProc.running = true;
    }

    function refresh() {
        radioProc.running = true;
        scanList(true);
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

    // Open the credential dialog for an enterprise network (username + password).
    function promptEnterprise(net) {
        wifi.pendingSsid = net.ssid;
        wifi.pendingIsEnterprise = true;
        wifi.status = "";
    }

    function connectEnterprise(ssid, user, password) {
        wifi.connectingSsid = ssid;
        wifi._connectSecurity = "enterprise";
        wifi._connectHadPassword = true;
        wifi.status = "Connecting to " + ssid + "…";
        connectProc.command = ["sh", "-c", wifi._enterpriseScript, "sh", ssid, user, password];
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
        // command set via scanList(); default covers the very first poll.
        command: ["nmcli", "-t", "-f", "ACTIVE,SIGNAL,SECURITY,SSID", "device", "wifi", "list", "--rescan", "auto"]
        stdout: StdioCollector { id: listC }
        // Only replace the list on a successful scan — a forced rescan that
        // NetworkManager rate-limits exits non-zero with no output, and wiping
        // the list on that would flicker the menu to "No networks found".
        onExited: (code) => { if (code === 0) wifi._parseList(listC.text); }
    }
    Process {
        id: connectProc
        stdout: StdioCollector { id: connOut }
        stderr: StdioCollector { id: connErr }
        onExited: (code) => {
            if (code === 0) {
                wifi.status = "Connected to " + wifi.connectingSsid;
                wifi.pendingSsid = "";
                wifi.pendingIsEnterprise = false;
                wifi.connectingSsid = "";
                wifi.refresh();
            } else if (wifi._connectSecurity !== "" && !wifi._connectHadPassword) {
                wifi.pendingSsid = wifi.connectingSsid;     // needs a password
                wifi.pendingIsEnterprise = false;
                wifi.status = "Password required for " + wifi.connectingSsid;
            } else {
                // Keep the dialog open (pendingSsid stays set) so credentials can
                // be corrected and resubmitted.
                const err = connErr.text.trim().split("\n").pop();
                wifi.status = "Failed: " + (err || "could not connect");
            }
        }
    }
    Process { id: toggleProc; onExited: (code) => wifi.refresh() }
    Process { id: discProc; onExited: (code) => wifi.refresh() }

    // periodic rescan while the popup is open ("auto" lets nmcli decide when the
    // cache is stale enough to hit the radio, so we don't trip its rate limit)
    Timer {
        interval: 8000
        running: wifi.active && wifi.wifiEnabled && wifi.nmAvailable
        repeat: true
        triggeredOnStart: true
        onTriggered: wifi.scanList(false)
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

    // Loading / empty state
    Row {
        width: parent.width
        spacing: 8
        visible: wifi.wifiEnabled && wifi.nmAvailable && wifi.networks.length === 0
        Spinner {
            size: 15
            color: Theme.subtext0
            visible: listProc.running
            running: listProc.running
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            text: listProc.running ? "Loading networks…" : "No networks found"
            color: Theme.subtext0
            font.family: Theme.font
            font.pixelSize: Theme.fontSizeSmall
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // Network list
    ListView {
        id: list
        width: parent.width
        height: Math.min(contentHeight, 216)
        visible: wifi.wifiEnabled && wifi.nmAvailable && wifi.networks.length > 0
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
                    else if (wifi._isEnterprise(modelData.security)) wifi.promptEnterprise(modelData);
                    else wifi.connect(modelData, "");
                }
            }
        }
    }

    // Credential dialog — a focusable layer surface (an xdg-popup can't reliably
    // take keyboard focus), centered below the bar while credentials are needed.
    // Handles both a plain password (WPA-PSK) and enterprise 802.1X, which also
    // asks for a username/identity (e.g. eduroam).
    PanelWindow {
        id: pwDialog
        visible: wifi.needsPassword
        focusable: true
        color: "transparent"
        anchors.top: true
        margins.top: 90
        exclusiveZone: 0          // overlay only — don't reserve space / push the bar
        implicitWidth: 360
        implicitHeight: pwCard.implicitHeight

        function submit() {
            if (wifi.pendingIsEnterprise) {
                if (userField.text.length > 0 && pwField.text.length > 0)
                    wifi.connectEnterprise(wifi.pendingSsid, userField.text, pwField.text);
            } else if (pwField.text.length > 0) {
                wifi.connect({ ssid: wifi.pendingSsid, security: "secured" }, pwField.text);
            }
        }
        function dismiss() { wifi.pendingSsid = ""; wifi.pendingIsEnterprise = false; wifi.status = ""; }

        onVisibleChanged: if (visible) {
            pwField.text = "";
            userField.text = "";
            if (wifi.pendingIsEnterprise) userField.forceActiveFocus();
            else pwField.forceActiveFocus();
        }

        Rectangle {
            id: pwCard
            anchors.fill: parent
            radius: Theme.popupRadius
            color: Qt.rgba(Theme.mantle.r, Theme.mantle.g, Theme.mantle.b, 1.0)
            border.width: 1
            border.color: Theme.surface1
            implicitHeight: pwCol.implicitHeight + Theme.popupPad * 2

            Column {
                id: pwCol
                x: Theme.popupPad
                y: Theme.popupPad
                width: parent.width - Theme.popupPad * 2
                spacing: 10

                Row {
                    width: parent.width
                    spacing: 9
                    Text {
                        text: wifi.pendingIsEnterprise ? Theme.icons.account : Theme.icons.lock
                        color: Theme.blue
                        font.family: Theme.font
                        font.pixelSize: Theme.iconSizeLarge
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Column {
                        width: parent.width - 40
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 0
                        Text {
                            width: parent.width
                            text: wifi.pendingSsid
                            color: Theme.text
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeLarge
                            font.bold: true
                            elide: Text.ElideRight
                        }
                        Text {
                            visible: wifi.pendingIsEnterprise
                            text: "Enterprise (802.1X) · PEAP"
                            color: Theme.subtext0
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall - 1
                        }
                    }
                }

                // Username / identity — enterprise only.
                Rectangle {
                    width: parent.width
                    height: 36
                    radius: 9
                    visible: wifi.pendingIsEnterprise
                    color: Theme.surface0
                    border.width: 1
                    border.color: userField.activeFocus ? Theme.blue : Theme.surface1
                    TextInput {
                        id: userField
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        selectionColor: Theme.blue
                        selectByMouse: true
                        clip: true
                        onAccepted: pwField.forceActiveFocus()
                        Keys.onEscapePressed: pwDialog.dismiss()
                    }
                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        verticalAlignment: Text.AlignVCenter
                        visible: userField.text.length === 0 && !userField.activeFocus
                        text: "Username  (e.g. you@institution)"
                        color: Theme.overlay0
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 36
                    radius: 9
                    color: Theme.surface0
                    border.width: 1
                    border.color: pwField.activeFocus ? Theme.blue : Theme.surface1
                    TextInput {
                        id: pwField
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                        selectionColor: Theme.blue
                        selectByMouse: true
                        clip: true
                        focus: true
                        onAccepted: pwDialog.submit()
                        Keys.onEscapePressed: pwDialog.dismiss()
                    }
                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        verticalAlignment: Text.AlignVCenter
                        visible: pwField.text.length === 0 && !pwField.activeFocus
                        text: "Password"
                        color: Theme.overlay0
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }

                Text {
                    width: parent.width
                    visible: wifi.status.startsWith("Failed") || wifi.status.startsWith("Password")
                    text: wifi.status
                    color: Theme.red
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                }

                Row {
                    width: parent.width
                    spacing: 8
                    Rectangle {
                        width: (parent.width - 8) / 2
                        height: 32
                        radius: 8
                        color: dConn.containsMouse ? Theme.blue : Theme.surface1
                        Text {
                            anchors.centerIn: parent
                            text: "Connect"
                            color: dConn.containsMouse ? Theme.crust : Theme.text
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall
                            font.bold: true
                        }
                        MouseArea {
                            id: dConn
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pwDialog.submit()
                        }
                    }
                    Rectangle {
                        width: (parent.width - 8) / 2
                        height: 32
                        radius: 8
                        color: dCanc.containsMouse ? Theme.surface2 : Theme.surface1
                        Text {
                            anchors.centerIn: parent
                            text: "Cancel"
                            color: Theme.text
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSizeSmall
                        }
                        MouseArea {
                            id: dCanc
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: pwDialog.dismiss()
                        }
                    }
                }
            }
        }
    }
}
