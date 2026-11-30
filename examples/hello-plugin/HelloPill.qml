import QtQuick
import CatppuccinBar

// A bar item. Declare the contract properties you use as plain properties;
// the bar assigns them after loading.
Pill {
    property var settings: ({})
    property string pluginId: ""

    icon: Theme.icons.check
    accent: Theme.pink
    label: "hi " + HelloState.count
    onClicked: HelloState.count++
}
