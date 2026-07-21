import QtQuick
import "../config"

// A translucent rounded panel used to give each piece of data its own area in
// the expanded square, with transparent gaps showing the desktop in between.
Rectangle {
    radius: Theme.tileRadius
    color: Qt.rgba(Theme.base.r, Theme.base.g, Theme.base.b, Theme.tileOpacity)
    border.width: 1
    border.color: Qt.rgba(Theme.surface0.r, Theme.surface0.g, Theme.surface0.b, 0.8)
}
