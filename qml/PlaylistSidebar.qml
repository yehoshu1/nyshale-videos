import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// The floating Playlist / Chapters / Plugins sidebar. It sits over the
// picture on the left (or right, as chosen in Layout › Sidebar Position).
Rectangle {
    id: root

    property real panelWidth: 328
    // Docked into the window layout (edge-to-edge video off) rather than
    // floating over the picture.
    property bool floating: true
    property bool cornerLeft: true
    readonly property bool liquid: Prefs.settings["liquidSidebar"] !== false
    readonly property string tab: Ui.leftTab
    readonly property var playlistItems: {
        return Player.playlistIndex >= -1 ? Player.playlist : []
    }
    readonly property var chapterItems: {
        return Player.chapter >= -1 && Player.chapters.length >= 0 ? Player.chapters : []
    }

    width: panelWidth
    radius: floating ? 18 : 0
    topLeftRadius: floating ? radius : (cornerLeft ? 12 : 0)
    bottomLeftRadius: floating ? radius : (cornerLeft ? 12 : 0)
    topRightRadius: floating ? radius : (cornerLeft ? 0 : 12)
    bottomRightRadius: floating ? radius : (cornerLeft ? 0 : 12)
    color: floating ? (liquid ? Theme.glassStrong : (Theme.dark ? "#242427" : "#f1f1f4")) : Theme.sidebarBg
    border.width: floating ? 1 : 0
    border.color: Theme.glassBorder
    clip: true

    Rectangle {
        visible: root.floating && root.liquid
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 90
        radius: root.radius
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.glassSheen }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    // ---- Header: close button + tab pill ---------------------------------
    Item {
        id: header
        x: 12
        y: 12
        width: parent.width - 24
        height: 36

        Rectangle {
            id: back
            width: 34
            height: 34
            radius: 17
            anchors.verticalCenter: parent.verticalCenter
            color: backMouse.pressed ? Theme.oscPressed : (backMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : (Theme.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05)))
            border.width: Theme.dark ? 0 : 1
            border.color: Theme.glassBorder
            Icon { anchors.centerIn: parent; name: "chevron-left"; size: 18; color: Theme.text }
            MouseArea {
                id: backMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Ui.leftOpen = false
            }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 34
            width: tabs.implicitWidth + 8
            radius: 17
            color: Theme.dark ? Qt.rgba(0.1176, 0.1176, 0.1294, 0.62) : Qt.rgba(0, 0, 0, 0.06)
            border.width: 1
            border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)

            Row {
                id: tabs
                anchors.centerIn: parent
                spacing: 2

                Repeater {
                    model: [
                        { key: "playlist", label: "Playlist", icon: "playlist" },
                        { key: "chapters", label: "Chapters", icon: "chapters" },
                        { key: "plugins", label: "Plugins", icon: "plugin" }
                    ]

                    Rectangle {
                        readonly property bool selected: root.tab === modelData.key
                        width: tabContent.implicitWidth + 16
                        height: 28
                        radius: 14
                        anchors.verticalCenter: parent.verticalCenter
                        color: selected ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.85)) : (tabMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent")

                        Row {
                            id: tabContent
                            anchors.centerIn: parent
                            spacing: 5
                            Icon { anchors.verticalCenter: parent.verticalCenter; name: modelData.icon; size: 15; color: selected ? Theme.text : Theme.text2 }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: selected
                                text: modelData.label
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                        }
                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Ui.leftTab = modelData.key
                        }
                    }
                }
            }
        }
    }

    // ---- Playlist --------------------------------------------------------
    Component {
        id: playlistPane
        Item {
            Column {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 8
                anchors.bottomMargin: 10
                spacing: 8

                // Actions: add, shuffle, loop, clear.
                RowLayout {
                    width: parent.width
                    spacing: 4

                    Rectangle {
                        height: 28
                        width: addRow.implicitWidth + 20
                        radius: 8
                        color: addMouse.pressed ? Theme.rowHover : (addMouse.containsMouse ? Theme.rowHover : (Theme.dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.04)))
                        border.width: 1
                        border.color: Theme.separator
                        Row {
                            id: addRow
                            anchors.centerIn: parent
                            spacing: 5
                            Icon { name: "plus"; size: 14; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                            Text { anchors.verticalCenter: parent.verticalCenter; text: "Add Files…"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium }
                        }
                        MouseArea {
                            id: addMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Ui.addFilesRequested()
                        }
                    }

                    Item { Layout.fillWidth: true }

                    IconButton {
                        iconName: "shuffle"
                        iconSize: 14
                        buttonSize: 28
                        iconColor: Theme.text2
                        hoverColor: Theme.rowHover
                        lit: Player.shuffle
                        tip: "Shuffle"
                        onClicked: Player.shuffle = !Player.shuffle
                    }
                    IconButton {
                        iconName: "loop"
                        iconSize: 15
                        buttonSize: 28
                        iconColor: Theme.text2
                        hoverColor: Theme.rowHover
                        lit: Player.loopPlaylist
                        tip: Player.loopPlaylist ? "Loop playlist: on" : "Loop playlist"
                        onClicked: Player.loopPlaylist = !Player.loopPlaylist
                    }
                    IconButton {
                        iconName: "trash"
                        iconSize: 14
                        buttonSize: 28
                        iconColor: Theme.text2
                        hoverColor: Theme.rowHover
                        tip: "Clear playlist (keep current)"
                        onClicked: Player.clearPlaylist()
                    }
                }

                ListView {
                    id: playlistList
                    width: parent.width
                    height: parent.height - 44
                    clip: true
                    spacing: 3
                    model: root.playlistItems
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: Rectangle {
                        id: plRow
                        readonly property bool current: modelData.current === true
                        width: playlistList.width
                        height: 44
                        radius: 8
                        color: current ? (Theme.dark ? Qt.rgba(0.0392, 0.5176, 1, 0.22) : Qt.rgba(0.0392, 0.5176, 1, 0.10)) : (rowMouse.containsMouse ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.04)) : "transparent")

                        Rectangle {
                            visible: plRow.current
                            x: 0
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: 26
                            radius: 1.5
                            color: Theme.accent
                        }

                        Row {
                            anchors.left: parent.left
                            anchors.leftMargin: 12
                            anchors.right: parent.right
                            anchors.rightMargin: 6
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                width: 18
                                text: plRow.current && Player.playing ? "▶" : ("" + (index + 1))
                                color: plRow.current ? Theme.accent : Theme.text3
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                horizontalAlignment: Text.AlignRight
                            }
                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: plRow.current ? "play" : "movie"
                                size: 14
                                color: plRow.current ? Theme.accent : Theme.text3
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - 18 - 14 - 24 - 28
                                spacing: 1
                                Text {
                                    width: parent.width
                                    text: modelData.title
                                    color: plRow.current ? Theme.text : Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: plRow.current ? Font.DemiBold : Font.Normal
                                    elide: Text.ElideMiddle
                                }
                                Text {
                                    width: parent.width
                                    visible: modelData.fileName !== modelData.title
                                    text: modelData.fileName
                                    color: Theme.text3
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    elide: Text.ElideMiddle
                                }
                            }
                        }

                        IconButton {
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            visible: playlistList.count > 1
                            iconName: "close"
                            iconSize: 12
                            buttonSize: 24
                            iconColor: Theme.text3
                            hoverColor: Theme.rowHover
                            tip: "Remove from playlist"
                            onClicked: Player.removeIndex(index)
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            anchors.rightMargin: 28
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Player.playIndex(index)
                        }
                    }

                    Item {
                        visible: playlistList.count === 0
                        width: playlistList.width
                        height: 160
                        Column {
                            anchors.centerIn: parent
                            spacing: 8
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "playlist"; size: 28; color: Theme.text3 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "The playlist is empty"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                        }
                    }
                }
            }
        }
    }

    // ---- Chapters --------------------------------------------------------
    Component {
        id: chaptersPane
        Item {
            Column {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                anchors.topMargin: 8
                anchors.bottomMargin: 10
                spacing: 8

                RowLayout {
                    width: parent.width
                    spacing: 6
                    Text {
                        text: root.chapterItems.length + (root.chapterItems.length === 1 ? " chapter" : " chapters")
                        color: Theme.text2
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        visible: root.chapterItems.length > 0
                        text: "Click a chapter to jump"
                        color: Theme.text3
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }

                ListView {
                    id: chapterList
                    width: parent.width
                    height: parent.height - 28
                    clip: true
                    spacing: 3
                    model: root.chapterItems
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: Rectangle {
                        id: chRow
                        readonly property bool current: Player.chapterIndexAt(Player.position) === index
                        width: chapterList.width
                        height: 40
                        radius: 8
                        color: current ? (Theme.dark ? Qt.rgba(0.0392, 0.5176, 1, 0.22) : Qt.rgba(0.0392, 0.5176, 1, 0.10)) : (chMouse.containsMouse ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.04)) : "transparent")

                        Rectangle {
                            visible: chRow.current
                            x: 0
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: 24
                            radius: 1.5
                            color: Theme.accent
                        }
                        Text {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 46
                            text: Theme.time(modelData.time)
                            color: chRow.current ? Theme.accent : Theme.text2
                            font.family: Theme.monoFamily
                            font.pixelSize: 11
                        }
                        Text {
                            x: 64
                            width: parent.width - 76
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.title
                            color: chRow.current ? Theme.text : Theme.text2
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: chRow.current ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            id: chMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Player.seek(modelData.time)
                                Ui.osd(modelData.title, "chapters", -1)
                            }
                        }
                    }

                    Item {
                        visible: chapterList.count === 0
                        width: chapterList.width
                        height: 160
                        Column {
                            anchors.centerIn: parent
                            spacing: 8
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "chapters"; size: 28; color: Theme.text3 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "This video has no chapters"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Chapters from the file (mkv, mp4) appear here."; color: Theme.text3; font.family: Theme.fontFamily; font.pixelSize: 10 }
                        }
                    }
                }
            }
        }
    }

    // ---- Plugins ---------------------------------------------------------
    Component {
        id: pluginsPane
        ScrollView {
            id: pluginScroll
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            Column {
                x: 12
                width: pluginScroll.availableWidth - 24
                spacing: 8

                Row {
                    spacing: 6
                    Icon { name: "plugin"; size: 13; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "BUILT-IN PLUGINS"
                        color: Theme.text2
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.6
                    }
                }

                Rectangle {
                    width: parent.width
                    radius: 12
                    color: Theme.cardBg
                    border.width: 1
                    border.color: Theme.cardBorder
                    height: pluginCol.height + 8

                    Column {
                        id: pluginCol
                        y: 4
                        width: parent.width
                        spacing: 0

                        Repeater {
                            model: [
                                { icon: "globe", title: "Online Subtitles", subtitle: "Search OpenSubtitles and load the result beside the video", key: "pluginOnlineSubtitles" },
                                { icon: "subtitles", title: "Local Subtitles", subtitle: "Pick up .srt, .ass and .vtt files named after the video", key: "pluginLocalSubtitles" },
                                { icon: "history", title: "Playback History", subtitle: "Remember where you stopped and list recent videos", key: "keepHistory" },
                                { icon: "music", title: "Music Mode", subtitle: "Play audio and concerts in a focused music layout", key: "pluginMusicMode" },
                                { icon: "movie", title: "Thumbnails", subtitle: "Draw covers for videos in the welcome library", key: "pluginThumbnails" },
                                { icon: "camera", title: "Screenshots", subtitle: "Save the current frame to " + Library.screenshotFolder, key: "pluginScreenshots" },
                                { icon: "eq", title: "Equalizer", subtitle: "10-band graphic equalizer with presets", key: "pluginEqualizer" }
                            ]

                            Item {
                                width: parent.width
                                height: 52

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 9
                                    Icon { name: modelData.icon; size: 16; color: Theme.text2; Layout.preferredWidth: 18 }
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text { Layout.fillWidth: true; text: modelData.title; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium; elide: Text.ElideRight }
                                        Text { Layout.fillWidth: true; text: modelData.subtitle; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 10; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
                                    }
                                    Toggle {
                                        checked: Prefs.settings[modelData.key] !== false
                                        onToggled: v => Prefs.setValue(modelData.key, v)
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    width: parent.width
                    text: "IINA plugins are JavaScript bundles built on its plugin API. Nyshale Videos keeps the same idea for its built-in tools and loads mpv scripts and an mpv.conf from its config folder when “Use mpv configuration” is enabled in Settings › Advanced."
                    color: Theme.text3
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    wrapMode: Text.Wrap
                    lineHeight: 1.25
                }

                // Plugin folder action.
                Rectangle {
                    width: parent.width
                    height: 32
                    radius: 8
                    color: folderMouse.containsMouse ? Theme.rowHover : (Theme.dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.04))
                    border.width: 1
                    border.color: Theme.separator
                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Icon { name: "folder-open"; size: 14; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Open Plugin Folder…"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium }
                    }
                    MouseArea {
                        id: folderMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Ui.openPluginFolderRequested()
                    }
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "GPL-3.0-or-later · no store, no accounts, no telemetry"
                    color: Theme.text3
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                }
                Item { width: 1; height: 2 }
            }
        }
    }

    Loader {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: 4
        sourceComponent: root.tab === "chapters" ? chaptersPane : root.tab === "plugins" ? pluginsPane : playlistPane
    }
}
