import QtQuick

// A level slider drawn as a tick scale with a marker, like a tuning dial.
// value is 0..1; drag or click to set (emits moved(v)); scroll steps 5%.
Item {
    id: slider

    property real value: 0
    property string tone: "normal"
    signal moved(real v)

    implicitWidth: 260
    implicitHeight: 26

    readonly property color ink: Theme.toneColor(tone)

    // Scale: a baseline with a tick every 10% (taller at 0, 50, 100).
    Rectangle { y: parent.height - 6; width: parent.width; height: 1; color: Theme.caption }
    Repeater {
        model: 11
        Rectangle {
            required property int index
            x: Math.round(index * (slider.width - 1) / 10)
            y: slider.height - 6 - height
            width: 1
            height: index % 5 === 0 ? 9 : 5
            color: Theme.caption
        }
    }
    // Lit span up to the marker.
    Rectangle {
        y: parent.height - 7
        width: Math.max(0, Math.min(1, slider.value)) * slider.width
        height: 3
        color: slider.ink
    }
    // Marker.
    Rectangle {
        width: 4
        height: slider.height - 4
        radius: 1
        y: 0
        x: Math.max(0, Math.min(slider.width - width, slider.value * slider.width - width / 2))
        color: slider.ink
        Behavior on x { enabled: !ma.pressed; NumberAnimation { duration: Theme.anim } }
    }

    MouseArea {
        id: ma
        anchors.fill: parent
        anchors.margins: -6
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function apply(mx) { slider.moved(Math.max(0, Math.min(1, (mx - 6) / slider.width))); }
        onPressed: (e) => apply(e.x)
        onPositionChanged: (e) => { if (pressed) apply(e.x); }
        onWheel: (w) => slider.moved(Math.max(0, Math.min(1, slider.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
