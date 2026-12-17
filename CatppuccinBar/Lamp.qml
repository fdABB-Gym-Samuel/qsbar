import QtQuick

// A row lamp: dark until its row needs attention (or is failing), then lit.
Rectangle {
    property string tone: "normal"
    readonly property bool lit: tone === "attention" || tone === "alarm"

    implicitWidth: 8
    implicitHeight: 8
    radius: width / 2
    color: lit ? Theme.toneColor(tone) : Theme.rule
    Behavior on color { ColorAnimation { duration: Theme.anim } }
}
