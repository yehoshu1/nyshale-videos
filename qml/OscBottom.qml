import QtQuick

// The docked Bottom On Screen Controller, as in IINA's docked UI: a dark bar
// at the foot of the picture with transport, time, seek bar, duration,
// volume and the quick buttons in a single row.
Rectangle {
    id: root
    readonly property bool hovered: oscHover.hovered
    HoverHandler { id: oscHover }

    property bool compact: Prefs.settings["compactInterface"] === true
    readonly property bool liquid: Prefs.settings["liquidOsc"] !== false

    height: compact ? 44 : 52
    color: liquid ? Qt.rgba(0.0627, 0.0627, 0.0706, 0.84) : "#111113"

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 1
        color: Qt.rgba(1, 1, 1, 0.08)
    }

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(parent.width - 24, 800)
        spacing: 6

        OscButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: "prev"
            iconSize: 17
            buttonSize: 30
            enabled: Player.canPrevious
            tip: "Previous (P)"
            onClicked: Player.previous()
        }
        OscButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: Player.ended ? "replay" : (Player.playing ? "pause" : "play")
            iconSize: 23
            buttonSize: 34
            tip: Player.playing ? "Pause (Space)" : "Play (Space)"
            onClicked: Player.playPause()
        }
        OscButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: "next"
            iconSize: 17
            buttonSize: 30
            enabled: Player.canNext
            tip: "Next (N)"
            onClicked: Player.next()
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.time(seek.scrubbing ? seek.scrubValue : Player.position)
            color: Theme.oscText
            opacity: 0.86
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.features: ({ "tnum": 1 })
        }

        Item {
            width: parent.width - 3 * 34 - 2 * 52 - volume.width - 5 * 30 - 6 * 6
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
                trackColor: Qt.rgba(1, 1, 1, 0.24)
                fillColor: "#ffffff"
                onSeekRequested: seconds => Player.seek(seconds)
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Theme.time(Player.duration)
            color: Theme.oscText
            opacity: 0.6
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.features: ({ "tnum": 1 })
        }

        Row {
            id: volume
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3

            OscButton {
                anchors.verticalCenter: parent.verticalCenter
                iconName: Player.muted || Player.volume === 0 ? "volume-mute" : "volume"
                iconSize: 17
                buttonSize: 28
                tip: Player.muted ? "Unmute (M)" : "Mute (M)"
                onClicked: Player.muted = !Player.muted
            }
            IinaSlider {
                anchors.verticalCenter: parent.verticalCenter
                width: 64
                from: 0
                to: 100
                value: Player.muted ? 0 : Player.volume
                trackColor: Qt.rgba(1, 1, 1, 0.26)
                fillColor: "#ffffff"
                onMoved: v => {
                    Player.muted = false
                    Player.volume = Math.round(v)
                }
                onEditingFinished: Ui.osd("Volume " + Player.volume + "%", "volume", Player.volume / 100)
            }
        }

        OscButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: "playlist"
            iconSize: 16
            buttonSize: 28
            tip: "Playlist and Chapters (B)"
            onClicked: Ui.toggleLeft("playlist")
        }
        OscButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: Ui.pip ? "pip-exit" : "pip"
            iconSize: 17
            buttonSize: 28
            tip: Ui.pip ? "Leave picture in picture" : "Picture in picture"
            onClicked: Ui.togglePip()
        }
        OscButton {
            anchors.verticalCenter: parent.verticalCenter
            iconName: "cc"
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
            anchors.verticalCenter: parent.verticalCenter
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
