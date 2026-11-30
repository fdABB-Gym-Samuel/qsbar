import QtQuick
import CatppuccinBar

// A dashboard tile; the grid sizes it. `settings` comes from home-manager.
StatTile {
    property var settings: ({})
    property bool expanded: false

    onSettingsChanged: console.log("hello plugin: tile settings greeting=" + settings.greeting)
    Component.onCompleted: console.log("hello plugin: tile onCompleted greeting=" + settings.greeting)

    icon: Theme.icons.check
    label: "Hello"
    accent: Theme.pink
    value: (settings.greeting ?? "Hello") + " " + HelloState.count
    onClicked: HelloState.count++
}
