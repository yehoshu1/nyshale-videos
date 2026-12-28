import QtQuick

// IINA 1.5's floating glass On Screen Controller: a rounded translucent
// capsule at the foot of the picture, transport in the middle, four quick
// buttons at the right, and under them the time, seek bar and duration.
Rectangle {
    id: root
    readonly property bool hovered: oscHover.hovered
    HoverHandler { id: oscHover }

    property bool compact: Prefs.settings["compactInterface"] === true
    property bool pip: false
    property real preferredWidth: compact ? 420 : 480
    readonly property bool liquid: Prefs.settings["liquidOsc"] !== false

    width: Math.min(preferredWidth, 560)
    height: layout.implicitHeight + (compact ? 14 : 18)
    radius: compact ? 12 : 15
    color: liquid ? "transparent" : "#1c1c1e"
    border.width: liquid ? 1 : 0
    border.color: Theme.oscBorder

    gradient: Gradient {
        GradientStop { position: 0; color: root.liquid ? Qt.rgba(0.24, 0.24, 0.26, 0.72) : "#252528" }
        GradientStop { position: 0.5; color: root.liquid ? Qt.rgba(0.19, 0.19, 0.21, 0.64) : "#1f1f22" }
        GradientStop { position: 1; color: root.liquid ? Qt.rgba(0.15, 0.15, 0.17, 0.72) : "#19191c" }
    }

    // A soft inner top highlight, the "liquid glass" edge.
    Rectangle {
        visible: root.liquid
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 1
        height: 1
        radius: 1
        color: Qt.rgba(1, 1, 1, 0.16)
    }

    Column {
        id: layout
        x: compact ? 12 : 16
        y: compact ? 7 : 9
        width: parent.width - 2 * x
        spacing: compact ? 2 : 4

        Item {
            width: parent.width
            height: root.pip ? 28 : (root.compact ? 30 : 34)

            // Transport, centred: previous, play/pause, next.
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.compact ? 6 : 12

                OscButton {
                    iconName: "prev"
                    iconSize: root.compact ? 16 : 19
                    buttonSize: root.compact ? 28 : 32
                    enabled: Player.canPrevious
                    tip: "Previous (P)"
                    onClicked: Player.previous()
                }
                OscButton {
                    iconName: Player.ended ? "replay" : (Player.playing ? "pause" : "play")
                    iconSize: root.compact ? 22 : 27
                    buttonSize: root.compact ? 34 : 40
                    tip: Player.playing ? "Pause (Space)" : "Play (Space)"
                    onClicked: Player.playPause()
                }
                OscButton {
                    iconName: "next"
                    iconSize: root.compact ? 16 : 19
                    buttonSize: root.compact ? 28 : 32
                    enabled: Player.canNext
                    tip: "Next (N)"
                    onClicked: Player.next()
                }
            }

            // Quick buttons at the right: playlist, picture in picture,
            // subtitles and the settings sidebar.
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: root.compact ? 0 : 2

                OscButton {
                    iconName: "playlist"
                    iconSize: 16
                    buttonSize: 28
                    tip: "Playlist and Chapters (B)"
                    onClicked: Ui.toggleLeft("playlist")
                }
                OscButton {
                    visible: !root.pip
                    iconName: Ui.pip ? "pip-exit" : "pip"
                    iconSize: 17
                    buttonSize: 28
                    tip: Ui.pip ? "Leave picture in picture" : "Picture in picture (⌃⌘P)"
                    onClicked: Ui.togglePip()
                }
                OscButton {
                    visible: !root.pip
                    iconName: Player.subtitleTracks.length > 0 && Player.subtitleTrack > 0 ? "cc" : "cc"
                    iconSize: 17
                    buttonSize: 28
                    lit: Player.subtitleTrack > 0
                    tip: "Subtitles"
                    onClicked: {
                        if (Ui.rightOpen && Ui.rightTab === "subtitles")
                            Ui.toggleRight()
                        else
                            Ui.openRight("subtitles")
                    }
                }
                OscButton {
                    visible: !root.pip
                    iconName: "gear"
                    iconSize: 17
                    buttonSize: 28
                    lit: Ui.rightOpen && Ui.rightTab === "layout"
                    tip: "Settings sidebar (S)"
                    onClicked: {
                        if (Ui.rightOpen && Ui.rightTab === "layout")
                            Ui.toggleRight()
                        else
                            Ui.openRight("layout")
                    }
                }
            }
        }

        Row {
            width: parent.width
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.time(root.pip ? Player.position : (seek.scrubbing ? seek.scrubValue : Player.position))
                color: Theme.oscText
                opacity: 0.82
                font.family: Theme.fontFamily
                font.pixelSize: root.compact ? 10 : 11
                font.features: ({ "tnum": 1 })
            }

            Item {
                width: parent.width - 2 * (root.compact ? 34 : 38) - 16
                height: seek.height
                anchors.verticalCenter: parent.verticalCenter

                SeekBar {
                    id: seek
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    compact: root.compact
                    position: Player.position
                    duration: Player.duration
                    chapters: Player.chapters
                    trackColor: Qt.rgba(1, 1, 1, 0.26)
                    fillColor: "#ffffff"
                    tickColor: Qt.rgba(1, 1, 1, 0.62)
                    thumbSize: root.compact ? 11 : 13
                    onSeekRequested: seconds => Player.seek(seconds)
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Theme.time(Player.duration)
                color: Theme.oscText
                opacity: 0.82
                font.family: Theme.fontFamily
                font.pixelSize: root.compact ? 10 : 11
                font.features: ({ "tnum": 1 })
                horizontalAlignment: Text.AlignRight
                width: root.compact ? 34 : 38
            }
        }
    }
}
