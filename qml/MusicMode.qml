import QtQuick
import QtQuick.Layouts

// IINA's standalone Music Mode: album art and track information, a calm
// gradient stage, big transport controls with a seek bar and volume, and
// the coming playlist at the right. Used for music, podcasts and concerts.
Rectangle {
    id: root

    readonly property string trackTitle: Player.mediaTitle.length > 0 ? Player.mediaTitle : Player.title
    readonly property string trackArtist: {
        const parts = []
        if (Player.mediaArtist.length > 0)
            parts.push(Player.mediaArtist)
        if (Player.mediaAlbum.length > 0)
            parts.push(Player.mediaAlbum)
        if (parts.length === 0)
            parts.push(Player.place.length > 0 ? Player.place : "Nyshale Videos")
        return parts.join(" — ")
    }
    readonly property var queue: {
        const all = Player.playlist
        const out = []
        const start = Player.playlistIndex + 1
        for (let i = start; i < all.length && out.length < 8; ++i)
            out.push(all[i])
        return out
    }

    bottomLeftRadius: Ui.fullscreen || Ui.pip ? 0 : 12
    bottomRightRadius: Ui.fullscreen || Ui.pip ? 0 : 12
    clip: true

    gradient: Gradient {
        GradientStop { position: 0; color: Theme.dark ? "#182236" : "#dfe9fb" }
        GradientStop { position: 0.5; color: Theme.dark ? "#1d1a2a" : "#e9e2f6" }
        GradientStop { position: 1; color: Theme.dark ? "#141518" : "#f1f1f5" }
    }

    // Soft glow circles behind the art.
    Rectangle {
        width: 520
        height: 520
        radius: 260
        x: parent.width * 0.04 - width * 0.3
        anchors.verticalCenter: parent.verticalCenter
        color: "#2a6cff"
        opacity: Theme.dark ? 0.22 : 0.16
    }
    Rectangle {
        width: 420
        height: 420
        radius: 210
        x: parent.width * 0.42
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: -120
        color: "#a855f7"
        opacity: Theme.dark ? 0.14 : 0.10
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 48
        anchors.rightMargin: 40
        anchors.topMargin: 28
        anchors.bottomMargin: 30
        spacing: 40

        // ---- Album art ---------------------------------------------------
        Item {
            Layout.preferredWidth: Math.min(340, root.height * 0.62)
            Layout.preferredHeight: Layout.preferredWidth
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: 16

            Rectangle {
                anchors.fill: parent
                anchors.margins: 6
                radius: 22
                color: "#000000"
                opacity: 0.28
                y: 10
            }
            Rectangle {
                anchors.fill: parent
                radius: 20
                gradient: Gradient {
                    GradientStop { position: 0; color: "#3b82f6" }
                    GradientStop { position: 0.55; color: "#7c3aed" }
                    GradientStop { position: 1; color: "#0f172a" }
                }
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.18)

                // Concentric "vinyl" grooves and a soft spotlight.
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.78
                    height: width
                    radius: width / 2
                    color: "transparent"
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.10)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.56
                    height: width
                    radius: width / 2
                    color: Qt.rgba(0.0392, 0.0471, 0.0941, 0.55)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, 0.12)
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width * 0.16
                    height: width
                    radius: width / 2
                    color: Theme.accent
                    border.width: 4
                    border.color: Qt.rgba(1, 1, 1, 0.25)
                }
                Icon {
                    anchors.centerIn: parent
                    name: "music"
                    size: 30
                    color: Qt.rgba(1, 1, 1, 0.9)
                }
                Rectangle {
                    x: 16
                    y: 16
                    width: 52
                    height: 20
                    radius: 10
                    color: Qt.rgba(0, 0, 0, 0.35)
                    Text {
                        anchors.centerIn: parent
                        text: "NOW PLAYING"
                        color: "#ffffff"
                        font.family: Theme.fontFamily
                        font.pixelSize: 8
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }
                }
            }
        }

        // ---- Track info and transport ------------------------------------
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            Item { Layout.fillHeight: true }

            Text {
                Layout.fillWidth: true
                text: root.trackTitle
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 30
                font.weight: Font.Bold
                elide: Text.ElideRight
            }
            Text {
                Layout.fillWidth: true
                Layout.topMargin: 6
                text: root.trackArtist
                color: Theme.text2
                font.family: Theme.fontFamily
                font.pixelSize: 16
                elide: Text.ElideRight
            }
            Row {
                Layout.topMargin: 14
                spacing: 8
                Rectangle {
                    height: 22
                    radius: 11
                    width: fmtLabel.implicitWidth + 16
                    color: Theme.dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.06)
                    Text {
                        id: fmtLabel
                        anchors.centerIn: parent
                        text: [Player.audioCodec.length > 0 ? Player.audioCodec.toUpperCase() : "", Player.quality, Theme.speed(Player.speed)].filter(s => s.length > 0).join(" · ")
                        color: Theme.text2
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        font.weight: Font.DemiBold
                    }
                }
                Rectangle {
                    visible: Player.subtitleTrack > 0
                    height: 22
                    radius: 11
                    width: subLabel.implicitWidth + 16
                    color: Theme.dark ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(0, 0, 0, 0.06)
                    Text {
                        id: subLabel
                        anchors.centerIn: parent
                        text: "Lyrics / Subtitles on"
                        color: Theme.text2
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }
            }

            // Seek bar with times.
            Item {
                Layout.fillWidth: true
                Layout.topMargin: 34
                implicitHeight: 48

                SeekBar {
                    id: musicSeek
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    position: Player.position
                    duration: Player.duration
                    chapters: Player.chapters
                    trackColor: Theme.dark ? Qt.rgba(1, 1, 1, 0.20) : Qt.rgba(0, 0, 0, 0.16)
                    fillColor: Theme.dark ? "#ffffff" : Theme.accent
                    tickColor: Theme.dark ? Qt.rgba(1, 1, 1, 0.45) : Qt.rgba(0, 0, 0, 0.3)
                    thumbSize: 15
                    onSeekRequested: seconds => Player.seek(seconds)
                }
                Text {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    text: Theme.time(musicSeek.scrubbing ? musicSeek.scrubValue : Player.position)
                    color: Theme.text2
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.features: ({ "tnum": 1 })
                }
                Text {
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    text: "−" + Theme.time(Math.max(0, Player.duration - Player.position))
                    color: Theme.text2
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.features: ({ "tnum": 1 })
                }
            }

            // Transport.
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 22
                spacing: 0

                Item { Layout.fillWidth: true }

                MusicButton {
                    iconName: "shuffle"
                    iconSize: 18
                    buttonSize: 36
                    lit: Player.shuffle
                    tip: "Shuffle"
                    onClicked: Player.shuffle = !Player.shuffle
                }
                Item { width: 18 }
                MusicButton {
                    iconName: "prev"
                    iconSize: 24
                    buttonSize: 48
                    enabled: Player.canPrevious
                    tip: "Previous"
                    onClicked: Player.previous()
                }
                Item { width: 12 }
                // Big blue play button.
                Rectangle {
                    width: 64
                    height: 64
                    radius: 32
                    color: playMouse.pressed ? "#0064d2" : (playMouse.containsMouse ? Theme.accentHover : Theme.accent)
                    scale: playMouse.pressed ? 0.96 : 1
                    Behavior on scale { NumberAnimation { duration: 80 } }
                    Icon {
                        anchors.centerIn: parent
                        name: Player.ended ? "replay" : (Player.playing ? "pause" : "play")
                        size: 28
                        color: "#ffffff"
                    }
                    MouseArea {
                        id: playMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Player.playPause()
                    }
                }
                Item { width: 12 }
                MusicButton {
                    iconName: "next"
                    iconSize: 24
                    buttonSize: 48
                    enabled: Player.canNext
                    tip: "Next"
                    onClicked: Player.next()
                }
                Item { width: 18 }
                MusicButton {
                    iconName: "loop"
                    iconSize: 18
                    buttonSize: 36
                    lit: Player.loopPlaylist || Player.loopFile
                    tip: Player.loopFile ? "Loop current file" : (Player.loopPlaylist ? "Loop playlist" : "Loop")
                    onClicked: {
                        if (Player.loopFile) {
                            Player.loopFile = false
                        } else if (!Player.loopPlaylist) {
                            Player.loopPlaylist = true
                        } else {
                            Player.loopPlaylist = false
                            Player.loopFile = true
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            // Volume + extras.
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 26
                spacing: 10

                MusicButton {
                    iconName: Player.muted || Player.volume === 0 ? "volume-mute" : (Player.volume < 50 ? "volume-low" : "volume")
                    iconSize: 18
                    buttonSize: 32
                    tip: "Mute"
                    onClicked: Player.muted = !Player.muted
                }
                IinaSlider {
                    Layout.fillWidth: true
                    Layout.maximumWidth: 300
                    from: 0
                    to: 100
                    value: Player.muted ? 0 : Player.volume
                    trackColor: Theme.dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.16)
                    fillColor: Theme.dark ? "#ffffff" : Theme.accent
                    onMoved: v => {
                        Player.muted = false
                        Player.volume = Math.round(v)
                    }
                    onEditingFinished: Ui.osd("Volume " + Player.volume + "%", "volume", Player.volume / 100)
                }
                Text {
                    text: Player.volume + "%"
                    color: Theme.text2
                    font.family: Theme.monoFamily
                    font.pixelSize: 11
                    Layout.preferredWidth: 36
                }
                Item { Layout.fillWidth: true }
                IconButton {
                    iconName: "camera"
                    iconSize: 17
                    buttonSize: 32
                    iconColor: Theme.text2
                    hoverColor: Theme.rowHover
                    tip: "Take a screenshot (S)"
                    onClicked: Player.takeScreenshot()
                }
                IconButton {
                    iconName: "playlist"
                    iconSize: 17
                    buttonSize: 32
                    iconColor: Theme.text2
                    hoverColor: Theme.rowHover
                    tip: "Show the playlist (B)"
                    lit: Ui.leftOpen
                    onClicked: Ui.toggleLeft("playlist")
                }
                Rectangle {
                    height: 30
                    width: exitRow.implicitWidth + 22
                    radius: 15
                    color: exitMouse.containsMouse ? Theme.rowHover : (Theme.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05))
                    border.width: 1
                    border.color: Theme.separator
                    Row {
                        id: exitRow
                        anchors.centerIn: parent
                        spacing: 6
                        Icon { name: "video"; size: 14; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Back to Video"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: exitMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Ui.musicMode = false
                    }
                }
            }

            Item { Layout.fillHeight: true }
        }

        // ---- Queue -------------------------------------------------------
        Rectangle {
            visible: root.width > 980
            Layout.preferredWidth: 250
            Layout.fillHeight: true
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            radius: 16
            color: Theme.dark ? Qt.rgba(0.0941, 0.098, 0.1176, 0.55) : Qt.rgba(1, 1, 1, 0.60)
            border.width: 1
            border.color: Theme.glassBorder

            Column {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                Text {
                    text: "UP NEXT"
                    color: Theme.text2
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    font.letterSpacing: 0.8
                }
                ListView {
                    id: queueList
                    width: parent.width
                    height: parent.height - 26
                    clip: true
                    spacing: 2
                    model: root.queue
                    boundsBehavior: Flickable.StopAtBounds

                    delegate: Rectangle {
                        width: queueList.width
                        height: 40
                        radius: 8
                        color: qMouse.containsMouse ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.04)) : "transparent"
                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 6
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8
                            Icon { name: "music"; size: 13; color: Theme.text3; anchors.verticalCenter: parent.verticalCenter }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 28
                                spacing: 1
                                Text { width: parent.width; text: modelData.title; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; elide: Text.ElideRight }
                                Text { width: parent.width; text: modelData.fileName || modelData.title; color: Theme.text3; font.family: Theme.fontFamily; font.pixelSize: 10; elide: Text.ElideMiddle }
                            }
                        }
                        MouseArea {
                            id: qMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Player.playIndex(modelData.index)
                        }
                    }

                    Item {
                        visible: root.queue.length === 0
                        width: queueList.width
                        height: 100
                        Column {
                            anchors.centerIn: parent
                            spacing: 6
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "check-circle"; size: 24; color: Theme.text3 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Nothing queued after this"; color: Theme.text3; font.family: Theme.fontFamily; font.pixelSize: 12 }
                        }
                    }
                }
            }
        }
    }
}
