import QtQuick

// A thin macOS-style slider: a dim track, a bright filled part and a round
// white thumb. Works with mouse, touch and scroll wheel.
Item {
    id: root

    property real from: 0
    property real to: 100
    property real value: 0
    property real stepSize: 0
    property real knobSize: 16
    property real trackHeight: 4
    property bool showFill: true
    property bool enabled: true
    property color trackColor: Theme.sliderTrack
    property color fillColor: Theme.sliderFill
    property color knobColor: Theme.sliderKnob
    // Double-click returns to this value (resetTo) when resetOnDoubleClick.
    property real resetTo: 0
    property bool resetOnDoubleClick: false

    signal moved(real value)
    signal editingFinished()

    readonly property real span: to - from
    readonly property real ratio: span > 0 ? Math.max(0, Math.min(1, (value - from) / span)) : 0
    readonly property bool dragging: mouse.pressed && mouse.active

    implicitHeight: 22
    height: implicitHeight

    function valueAt(x) {
        const r = Math.max(0, Math.min(1, x / Math.max(1, width)))
        let v = from + r * span
        if (stepSize > 0)
            v = from + Math.round((v - from) / stepSize) * stepSize
        return Math.max(from, Math.min(to, v))
    }

    Rectangle {
        id: track
        x: 0
        width: root.width
        height: root.trackHeight
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        color: root.trackColor
        opacity: root.enabled ? 1 : 0.5
    }

    Rectangle {
        visible: root.showFill
        x: 0
        width: knob.x + knob.width / 2
        height: root.trackHeight
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        color: root.fillColor
        opacity: root.enabled ? 1 : 0.5
    }

    Rectangle {
        id: knob
        width: root.knobSize
        height: root.knobSize
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(root.width - width, root.ratio * root.width - width / 2))
        color: root.knobColor
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.12)
        opacity: root.enabled ? 1 : 0.6
        scale: mouse.pressed && mouse.active ? 1.12 : 1
        Behavior on scale { NumberAnimation { duration: Theme.motionFast } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.topMargin: -8
        anchors.bottomMargin: -8
        enabled: root.enabled
        hoverEnabled: true
        preventStealing: true
        acceptedButtons: Qt.LeftButton
        cursorShape: Qt.PointingHandCursor
        property bool active: false
        onPressed: e => {
            active = true
            root.moved(root.valueAt(e.x))
        }
        onPositionChanged: e => {
            if (active)
                root.moved(root.valueAt(e.x))
        }
        onReleased: {
            if (active) {
                active = false
                root.editingFinished()
            }
        }
        onCanceled: active = false
        onDoubleClicked: e => {
            if (root.resetOnDoubleClick) {
                root.moved(root.resetTo)
                root.editingFinished()
            }
        }
        onWheel: e => {
            const dir = e.angleDelta.y > 0 ? 1 : -1
            const step = root.stepSize > 0 ? root.stepSize : root.span / 50
            root.moved(Math.max(root.from, Math.min(root.to, root.value + dir * step)))
            root.editingFinished()
        }
    }
}
