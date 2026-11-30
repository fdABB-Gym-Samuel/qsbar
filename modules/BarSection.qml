import QtQuick
import QtQuick.Layouts
import CatppuccinBar

// One section (left / center / right) of the top bar: the configured items
// in order, with a separator between each pair of visible items.
//
// A hidden item keeps its slot (width 0, clipped) instead of being made
// invisible: hiding the slot would hide the item too, and then we could no
// longer tell when the item wants to come back.
RowLayout {
    id: section

    property var refs: []
    property var screen: null
    property bool expanded: false

    spacing: 0

    Repeater {
        id: rep
        model: section.refs

        RowLayout {
            id: cell
            required property string modelData
            required property int index

            readonly property bool shown: loader.shown
            // A separator goes before this item if any earlier item is shown.
            readonly property bool needsSep: {
                if (!shown || rep.count === 0) return false;
                for (let i = 0; i < index; i++) {
                    const c = rep.itemAt(i);
                    if (c && c.shown) return true;
                }
                return false;
            }

            spacing: Theme.gap
            clip: true
            Layout.leftMargin: needsSep ? Theme.gap : 0
            Layout.preferredWidth: shown ? implicitWidth : 0
            Layout.maximumWidth: shown ? implicitWidth : 0

            Separator { visible: cell.needsSep }

            SlotLoader {
                id: loader
                ref: cell.modelData
                kind: "bar"
                screen: section.screen
                expanded: section.expanded
            }
        }
    }
}
