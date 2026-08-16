import QtQuick
import Quickshell.Io
import "../config"
import "../modules"

// Network detail popup + Wi-Fi management. Reads the shared NetInfo service.
DetailPopup {
    id: popup
    contentWidth: 290
    title: "Network"
    headerIcon: NetInfo.netState === "wifi" ? Theme.icons.wifi
              : NetInfo.netState === "eth"  ? Theme.icons.ethernet
              :                               Theme.icons.wifiOff
    headerColor: NetInfo.captivePortal ? Theme.yellow
               : NetInfo.netState === "disconnected" ? Theme.red : Theme.green

    // Opens a plain-HTTP page; a captive portal intercepts it and redirects to
    // its sign-in page in the user's default browser.
    Process { id: portalProc; command: ["xdg-open", "http://neverssl.com"] }

    // Captive-portal banner: connected to the AP but the internet is gated
    // behind a web login (hotels, airports, campus guest Wi-Fi, …).
    Rectangle {
        width: parent.width
        visible: NetInfo.captivePortal
        radius: 10
        color: portalMa.containsMouse ? Qt.rgba(Theme.yellow.r, Theme.yellow.g, Theme.yellow.b, 0.18)
                                      : Qt.rgba(Theme.yellow.r, Theme.yellow.g, Theme.yellow.b, 0.10)
        border.width: 1
        border.color: Theme.yellow
        implicitHeight: portalRow.implicitHeight + 18

        Row {
            id: portalRow
            x: 11
            width: parent.width - 22
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9
            Text {
                text: Theme.icons.web
                color: Theme.yellow
                font.family: Theme.font
                font.pixelSize: Theme.iconSizeLarge
                anchors.verticalCenter: parent.verticalCenter
            }
            Column {
                width: parent.width - 40
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Text {
                    text: "Sign in to network"
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: true
                }
                Text {
                    width: parent.width
                    text: "This network needs a web login — open it"
                    color: Theme.subtext0
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSizeSmall - 1
                    wrapMode: Text.WordWrap
                }
            }
        }
        MouseArea {
            id: portalMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: portalProc.running = true
        }
    }

    Column {
        width: parent.width
        spacing: 6

        PopupRow { label: "SSID"; value: NetInfo.ssid || "—"; visible: NetInfo.netState === "wifi" }

        PopupRow { label: "Signal"; value: NetInfo.signalPct + "%"; visible: NetInfo.netState === "wifi" && NetInfo.signalPct > 0 }
        Meter {
            width: parent.width
            visible: NetInfo.netState === "wifi" && NetInfo.signalPct > 0
            value: NetInfo.signalPct / 100
            fill: NetInfo.signalPct > 60 ? Theme.green : NetInfo.signalPct > 30 ? Theme.peach : Theme.red
        }

        PopupRow { label: "IP address"; value: NetInfo.ip || "—"; visible: NetInfo.ip !== "" }
    }

    Rectangle { width: parent.width; height: 1; color: Theme.surface0 }

    // Wi-Fi management (toggle, scan, connect) via nmcli.
    WifiMenu {
        width: parent.width
        active: popup.isOpen
    }
}
