import QtQuick
import CatppuccinBar

// A bar item. `settings`/`pluginId` may be `required` (given at creation);
// `screen`/`expanded` must be plain properties (bound after loading).
Pill {
    required property var settings
    property string pluginId: ""

    icon: Theme.icons.check
    accent: Theme.pink
    label: "hi " + HelloState.count
    onClicked: HelloState.count++
    Component.onCompleted: console.log("hello plugin: pill onCompleted greeting=" + settings.greeting)
    onSettingsChanged: console.log("hello plugin: pill settings greeting=" + settings.greeting)
}
