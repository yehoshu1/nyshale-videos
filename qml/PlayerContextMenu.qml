import QtQuick
import QtQuick.Controls

// The right-click menu over the picture, with the same items IINA offers:
// play/pause, sidebar shortcuts, speed, audio, subtitles, picture shape,
// loop and shuffle, screenshot, picture in picture, full screen and
// Show in Files. It opens where the pointer clicked.
Item {
    id: root

    visible: Ui.contextMenuOpen
    anchors.fill: parent
    z: 80

    // Clicking anywhere else closes the menu.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: Ui.contextMenuOpen = false
    }

    readonly property var entries: [
        { kind: "action", text: Player.playing ? "Pause" : "Play", icon: Player.playing ? "pause" : "play", shortcut: "Space", run: () => Player.playPause() },
        { kind: "action", text: "Next in playlist", icon: "next", shortcut: "N", enabled: Player.canNext, run: () => Player.next() },
        { kind: "action", text: "Previous in playlist", icon: "prev", shortcut: "P", enabled: Player.canPrevious, run: () => Player.previous() },
        { kind: "sep" },
        { kind: "action", text: "Playlist and Chapters", icon: "playlist", shortcut: "B", run: () => Ui.toggleLeft("playlist") },
        { kind: "action", text: "Settings Sidebar", icon: "sidebar-right", shortcut: "S", run: () => Ui.toggleRight() },
        { kind: "action", text: "Inspector", icon: "tune", shortcut: "I", run: () => Ui.toggleInspector() },
        { kind: "sub", text: "Speed", icon: "speed", items: [
            { text: "0.25×", check: Math.abs(Player.speed - 0.25) < 0.01, run: () => Player.speed = 0.25 },
            { text: "0.5×", check: Math.abs(Player.speed - 0.5) < 0.01, run: () => Player.speed = 0.5 },
            { text: "0.75×", check: Math.abs(Player.speed - 0.75) < 0.01, run: () => Player.speed = 0.75 },
            { text: "Normal (1×)", check: Math.abs(Player.speed - 1) < 0.01, run: () => Player.speed = 1 },
            { text: "1.25×", check: Math.abs(Player.speed - 1.25) < 0.01, run: () => Player.speed = 1.25 },
            { text: "1.5×", check: Math.abs(Player.speed - 1.5) < 0.01, run: () => Player.speed = 1.5 },
            { text: "1.75×", check: Math.abs(Player.speed - 1.75) < 0.01, run: () => Player.speed = 1.75 },
            { text: "2×", check: Math.abs(Player.speed - 2) < 0.01, run: () => Player.speed = 2 },
            { text: "3×", check: Math.abs(Player.speed - 3) < 0.01, run: () => Player.speed = 3 },
            { text: "4×", check: Math.abs(Player.speed - 4) < 0.01, run: () => Player.speed = 4 }
        ] },
        { kind: "sub", text: "Audio", icon: "audio", items: audioItems() },
        { kind: "sub", text: "Subtitles", icon: "subtitles", items: subtitleItems() },
        { kind: "sub", text: "Aspect Ratio", icon: "aspect", items: [
            { text: "Default", check: Player.aspect === "", run: () => Player.aspect = "" },
            { text: "4:3", check: Player.aspect === "4:3", run: () => Player.aspect = "4:3" },
            { text: "16:9", check: Player.aspect === "16:9", run: () => Player.aspect = "16:9" },
            { text: "16:10", check: Player.aspect === "16:10", run: () => Player.aspect = "16:10" },
            { text: "21:9", check: Player.aspect === "21:9", run: () => Player.aspect = "21:9" }
        ] },
        { kind: "sub", text: "Rotation", icon: "rotate", items: [
            { text: "0°", check: Player.rotation === 0, run: () => Player.rotation = 0 },
            { text: "90°", check: Player.rotation === 90, run: () => Player.rotation = 90 },
            { text: "180°", check: Player.rotation === 180, run: () => Player.rotation = 180 },
            { text: "270°", check: Player.rotation === 270, run: () => Player.rotation = 270 }
        ] },
        { kind: "sep" },
        { kind: "action", text: "Take a Screenshot", icon: "camera", shortcut: "Ctrl+S", run: () => Player.takeScreenshot() },
        { kind: "action", text: Player.loopFile ? "Stop Looping File" : "Loop File", icon: "loop", shortcut: "L", check: Player.loopFile, run: () => Player.loopFile = !Player.loopFile },
        { kind: "action", text: "Loop Playlist", icon: "loop", shortcut: "⇧L", check: Player.loopPlaylist, run: () => Player.loopPlaylist = !Player.loopPlaylist },
        { kind: "action", text: "Shuffle Playlist", icon: "shuffle", check: Player.shuffle, run: () => Player.shuffle = !Player.shuffle },
        { kind: "sep" },
        { kind: "action", text: "Picture in Picture", icon: Ui.pip ? "pip-exit" : "pip", shortcut: "Ctrl+P", run: () => Ui.togglePip() },
        { kind: "action", text: Ui.fullscreen ? "Exit Full Screen" : "Enter Full Screen", icon: "fullscreen", shortcut: "F", run: () => Ui.toggleFullscreen() },
        { kind: "action", text: "Music Mode", icon: "music", shortcut: "T", run: () => Ui.toggleMusicMode() },
        { kind: "sep" },
        { kind: "action", text: "Search Subtitles Online…", icon: "globe", shortcut: "G", run: () => Ui.openSubtitleSearch() },
        { kind: "action", text: "Show in Files", icon: "folder-open", enabled: Player.path.length > 0 && Player.path.indexOf("://") < 0, run: () => Library.showInFiles(Player.path) },
        { kind: "action", text: "Playback Info", icon: "info", run: () => Ui.openInspector("info") },
        { kind: "action", text: "Settings…", icon: "gear", shortcut: "Ctrl+,", run: () => Ui.openSettings("general") }
    ]

    function audioItems() {
        if (Player.audioTracks.length === 0)
            return [{ text: "No audio in this video", enabled: false }]
        return Player.audioTracks.map(t => ({ text: t.label, check: t.id === Player.audioTrack, run: () => Player.setAudioTrack(t.id) }))
    }
    function subtitleItems() {
        const items = [{ text: "Off", check: Player.subtitleTrack === 0, run: () => Player.setSubtitleTrack(0) }]
        for (const t of Player.subtitleTracks)
            items.push({ text: t.label, check: t.id === Player.subtitleTrack, run: () => Player.setSubtitleTrack(t.id) })
        items.push({ sep: true })
        items.push({ text: "Search Online (OpenSubtitles)…", icon: "globe", run: () => Ui.openSubtitleSearch() })
        items.push({ text: "Load from File…", icon: "folder", run: () => Ui.openSubtitleFileRequested() })
        return items
    }

    // The main menu card.
    Rectangle {
        id: menu
        x: Math.max(8, Math.min(root.width - width - 8, Ui.contextMenuX))
        y: Math.max(8, Math.min(root.height - Math.min(height, root.height - 16) - 8, Ui.contextMenuY))
        width: 268
        height: Math.min(menuCol.implicitHeight + 10, root.height - 16)
        radius: 10
        color: Theme.menuBg
        border.width: 1
        border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.12)
        clip: true

        Flickable {
            anchors.fill: parent
            anchors.margins: 5
            contentHeight: menuCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            Column {
                id: menuCol
                width: parent.width

                Repeater {
                    model: root.entries

                    Item {
                        width: menuCol.width
                        height: modelData.kind === "sep" ? 9 : 30

                        Rectangle {
                            visible: modelData.kind === "sep"
                            anchors.centerIn: parent
                            width: parent.width
                            height: 1
                            color: Theme.separator
                        }

                        Rectangle {
                            visible: modelData.kind !== "sep"
                            anchors.fill: parent
                            radius: 6
                            color: entryMouse.containsMouse && modelData.enabled !== false ? Theme.accent : (modelData.kind === "sub" && subOpen.visible ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05)) : "transparent")
                            opacity: modelData.enabled === false ? 0.4 : 1

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 9
                                anchors.right: parent.right
                                anchors.rightMargin: 9
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 9

                                Icon {
                                    visible: modelData.icon !== undefined && modelData.icon.length > 0
                                    name: modelData.icon || "dot"
                                    size: 15
                                    color: entryMouse.containsMouse && modelData.enabled !== false ? "#ffffff" : Theme.text
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 15 - 9 - (shortcutText.visible ? shortcutText.width + 8 : 0) - (checkIcon.visible ? 18 : 0) - 9
                                    text: modelData.text || ""
                                    color: entryMouse.containsMouse && modelData.enabled !== false ? "#ffffff" : Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }
                                Text {
                                    id: shortcutText
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: modelData.shortcut !== undefined && (modelData.shortcut || "").length > 0
                                    text: modelData.shortcut || ""
                                    color: entryMouse.containsMouse && modelData.enabled !== false ? Qt.rgba(1, 1, 1, 0.8) : Theme.text3
                                    font.family: Theme.monoFamily
                                    font.pixelSize: 10
                                }
                                Icon {
                                    id: checkIcon
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: modelData.kind === "sub" || modelData.check === true
                                    name: modelData.kind === "sub" ? "chevron-right" : "check"
                                    size: 13
                                    color: entryMouse.containsMouse && modelData.enabled !== false ? "#ffffff" : Theme.text2
                                }
                            }

                            MouseArea {
                                id: entryMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: modelData.kind !== "sep" && modelData.enabled !== false
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.kind === "action") {
                                        Ui.contextMenuOpen = false
                                        modelData.run()
                                    } else if (modelData.kind === "sub") {
                                        subModel = modelData
                                        subOpen.visible = true
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // The submenu card for Speed / Audio / Subtitles / Aspect / Rotation.
    property var subModel: null
    Rectangle {
        id: subOpen
        visible: false
        x: Math.min(root.width - width - 8, menu.x + menu.width + 2)
        y: Math.max(8, Math.min(root.height - height - 8, menu.y + 6))
        width: 244
        height: Math.min(subCol.implicitHeight + 10, root.height - 16)
        radius: 10
        color: Theme.menuBg
        border.width: 1
        border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.12)
        clip: true
        z: 2

        Flickable {
            anchors.fill: parent
            anchors.margins: 5
            contentHeight: subCol.implicitHeight
            boundsBehavior: Flickable.StopAtBounds
            clip: true

            Column {
                id: subCol
                width: parent.width

                Repeater {
                    model: subOpen.visible && root.subModel ? root.subModel.items : []

                    Item {
                        width: subCol.width
                        height: modelData.sep === true ? 9 : 29

                        Rectangle {
                            visible: modelData.sep === true
                            anchors.centerIn: parent
                            width: parent.width
                            height: 1
                            color: Theme.separator
                        }
                        Rectangle {
                            visible: modelData.sep !== true
                            anchors.fill: parent
                            radius: 6
                            color: subMouse.containsMouse && modelData.enabled !== false ? Theme.accent : "transparent"
                            opacity: modelData.enabled === false ? 0.4 : 1

                            Row {
                                anchors.left: parent.left
                                anchors.leftMargin: 9
                                anchors.right: parent.right
                                anchors.rightMargin: 9
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 7

                                Icon {
                                    visible: modelData.icon !== undefined
                                    name: modelData.icon || "dot"
                                    size: 14
                                    color: subMouse.containsMouse && modelData.enabled !== false ? "#ffffff" : Theme.text
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - (checkMark.visible ? 20 : 0) - (modelData.icon !== undefined ? 20 : 0)
                                    text: modelData.text || ""
                                    color: subMouse.containsMouse && modelData.enabled !== false ? "#ffffff" : Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                }
                                Icon {
                                    id: checkMark
                                    visible: modelData.check === true
                                    name: "check"
                                    size: 13
                                    color: subMouse.containsMouse && modelData.enabled !== false ? "#ffffff" : Theme.accent
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                            MouseArea {
                                id: subMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: modelData.sep !== true && modelData.enabled !== false
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Ui.contextMenuOpen = false
                                    if (modelData.run)
                                        modelData.run()
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Clicking anywhere on the scrim also clears a submenu.
    onVisibleChanged: if (!visible) subOpen.visible = false
    Connections {
        target: Ui
        function onContextMenuOpenChanged() {
            if (!Ui.contextMenuOpen)
                subOpen.visible = false
        }
    }
}
