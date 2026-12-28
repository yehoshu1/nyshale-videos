import QtQuick

// One band of the graphic equalizer: a vertical slider running from +12 dB
// at the top through 0 in the middle to −12 dB at the bottom.
Item {
    id: root

    property real value: 0
    property string label: "1K"
    property real from: -12
    property real to: 12

    signal moved(real value)

    implicitWidth: 30
    implicitHeight: 112
    width: implicitWidth
    height: implicitHeight

    readonly property real ratio: (Math.max(from, Math.min(to, value)) - from) / (to - from)
    readonly property real trackTop: 8
    readonly property real trackHeight: height - 34
    readonly property real knobY: trackTop + (1 - ratio) * trackHeight

    Rectangle {
        x: (parent.width - width) / 2
        y: root.trackTop
        width: 4
        height: root.trackHeight
        radius: 2
        color: Theme.sliderTrack
    }

    // The zero line.
    Rectangle {
        x: (parent.width - width) / 2 - 4
        y: root.trackTop + root.trackHeight / 2
        width: 12
        height: 1
        color: Theme.separator
    }

    // Filled part from 0 dB to the knob.
    Rectangle {
        x: (parent.width - width) / 2
        width: 4
        height: Math.abs(root.knobY - (root.trackTop + root.trackHeight / 2))
        y: Math.min(root.knobY, root.trackTop + root.trackHeight / 2)
        radius: 2
        color: Theme.sliderFill
        opacity: 0.85
    }

    Rectangle {
        width: 14
        height: 14
        radius: 7
        x: (parent.width - width) / 2
        y: Math.max(root.trackTop - 4, Math.min(root.trackTop + root.trackHeight - 10, root.knobY - 7))
        color: "#ffffff"
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.16)
        scale: mouse.pressed ? 1.15 : (mouse.containsMouse ? 1.08 : 1)
        Behavior on scale { NumberAnimation { duration: Theme.motionFast } }
    }

    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - 18
        text: root.label
        color: Theme.text2
        font.family: Theme.fontFamily
        font.pixelSize: 10
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        preventStealing: true
        cursorShape: Qt.PointingHandCursor

        function valueAt(y) {
            const r = 1 - Math.max(0, Math.min(1, (y - root.trackTop) / root.trackHeight))
            const raw = root.from + r * (root.to - root.from)
            return Math.max(root.from, Math.min(root.to, Math.round(raw * 2) / 2))
        }
        onPressed: e => root.moved(valueAt(e.y))
        onPositionChanged: e => {
            if (pressed)
                root.moved(valueAt(e.y))
        }
        onDoubleClicked: root.moved(0)
    }
}
