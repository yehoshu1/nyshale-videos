import QtQuick

// IINA's seek bar: a thin rounded track with chapter ticks, a round thumb,
// drag-to-scrub and a hover bubble with the time and chapter under the
// pointer. Works over the picture (light colours) and in docked bars.
Item {
    id: root

    property real position: 0
    property real duration: 0
    property var chapters: []
    property color trackColor: Theme.sliderTrack
    property color fillColor: "#ffffff"
    property color tickColor: Qt.rgba(1, 1, 1, 0.55)
    property color bubbleColor: Qt.rgba(0.0784, 0.0784, 0.0863, 0.94)
    property bool compact: false
    property real thumbSize: compact ? 12 : 14

    signal seekRequested(real seconds)

    readonly property bool ready: duration > 0.05
    readonly property real ratio: ready ? Math.max(0, Math.min(1, scrubbing ? scrubValue / duration : position / duration)) : 0
    property bool scrubbing: false
    property real scrubValue: 0
    property bool hovered: false
    property real hoverX: 0

    implicitHeight: compact ? 20 : 24

    function secondsAt(x) {
        if (!ready)
            return 0
        return Math.max(0, Math.min(duration, Math.max(0, Math.min(1, x / Math.max(1, width))) * duration))
    }

    function chapterLabelAt(seconds) {
        let found = ""
        if (chapters && chapters.length > 0) {
            for (let i = 0; i < chapters.length; ++i) {
                if (chapters[i].time <= seconds + 0.001)
                    found = chapters[i].title
            }
        }
        return found
    }

    // Track and fill.
    Rectangle {
        id: track
        x: 0
        width: root.width
        height: root.compact ? 3 : 4
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        color: root.trackColor
    }

    Rectangle {
        x: 0
        width: thumb.x + thumb.width / 2
        height: track.height
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        color: root.fillColor
        opacity: root.ready ? 1 : 0.45
    }

    // Chapter ticks.
    Repeater {
        model: root.chapters || []

        Rectangle {
            visible: root.ready && index > 0 && modelData.time > 0 && modelData.time < root.duration
            x: root.ready ? (modelData.time / root.duration) * root.width - width / 2 : 0
            width: 2
            height: root.compact ? 7 : 9
            radius: 1
            anchors.verticalCenter: parent.verticalCenter
            color: root.tickColor
            opacity: 0.85
        }
    }

    // Hover / drag highlight on the track.
    Rectangle {
        visible: root.ready && (root.hovered || root.scrubbing)
        x: 0
        width: thumb.x + thumb.width / 2
        height: track.height
        radius: height / 2
        anchors.verticalCenter: parent.verticalCenter
        color: Qt.rgba(1, 1, 1, 0.22)
    }

    // Thumb.
    Rectangle {
        id: thumb
        width: root.thumbSize
        height: root.thumbSize
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        visible: root.ready
        x: Math.max(0, Math.min(root.width - width, root.ratio * root.width - width / 2))
        color: "#ffffff"
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.18)
        scale: root.scrubbing ? 1.25 : (root.hovered ? 1.12 : 1)
        Behavior on scale { NumberAnimation { duration: Theme.motionFast } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        anchors.topMargin: -8
        anchors.bottomMargin: -6
        hoverEnabled: true
        enabled: root.ready
        preventStealing: true
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered = true
        onExited: {
            root.hovered = false
            if (!root.scrubbing)
                root.hoverX = 0
        }
        onPositionChanged: e => {
            root.hoverX = e.x
            root.hovered = true
        }
        onPressed: e => {
            root.scrubbing = true
            root.scrubValue = root.secondsAt(e.x)
            root.hoverX = e.x
        }
        onReleased: e => {
            if (root.scrubbing) {
                const target = root.secondsAt(e.x)
                root.scrubbing = false
                root.seekRequested(target)
            }
        }
        onCanceled: root.scrubbing = false
        onWheel: e => {
            const step = e.angleDelta.y > 0 ? 5 : -5
            root.seekRequested(Math.max(0, Math.min(root.duration, root.position + step)))
        }
    }

    // The bubble above the bar: time and chapter under the pointer.
    Rectangle {
        id: bubble
        visible: root.ready && (root.hovered || root.scrubbing)
        z: 20
        readonly property real shownSeconds: root.scrubbing ? root.scrubValue : root.secondsAt(root.hoverX)
        readonly property string chapter: root.chapterLabelAt(shownSeconds)
        width: bubbleCol.implicitWidth + 18
        height: bubbleCol.implicitHeight + 10
        radius: 7
        color: root.bubbleColor
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
        x: Math.max(-4, Math.min(root.width - width + 4, (root.scrubbing ? (root.scrubValue / Math.max(0.001, root.duration)) * root.width : root.hoverX) - width / 2))
        y: -height - 10

        Column {
            id: bubbleCol
            anchors.centerIn: parent
            spacing: 1
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Theme.time(bubble.shownSeconds)
                color: "#ffffff"
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: bubble.chapter.length > 0
                text: bubble.chapter
                color: Qt.rgba(1, 1, 1, 0.68)
                font.family: Theme.fontFamily
                font.pixelSize: 10
                elide: Text.ElideRight
                width: Math.min(implicitWidth, 170)
            }
        }
    }
}
