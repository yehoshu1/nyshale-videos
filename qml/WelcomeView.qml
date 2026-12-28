import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// The welcome and library window shown when no video is open: a left
// navigation column, quick actions (open file, URL, folder, settings), the
// continue-watching shelf, the folders and videos in the Videos library,
// and the playback history. Everything is local.
Item {
    id: root

    property string section: "welcome" // "welcome" | "history"
    property string folderPath: Library.videosFolder
    property int libraryRevision: 0
    readonly property bool atRoot: folderPath === Library.videosFolder

    readonly property var recentPaths: {
        return Positions.revision >= 0 ? Positions.recent(8) : []
    }
    readonly property var videos: {
        return root.libraryRevision >= 0 && root.folderPath.length > 0 ? Library.videosIn(root.folderPath) : []
    }
    readonly property var folders: {
        return root.libraryRevision >= 0 && root.folderPath.length > 0 ? Library.foldersIn(root.folderPath) : []
    }
    readonly property var historyItems: {
        return Positions.revision >= 0 ? Positions.history() : []
    }

    Connections {
        target: Library
        function onFolderChanged(path) { root.libraryRevision++ }
    }

    function enterFolder(path) {
        folderPath = path
        Library.watch(path)
    }
    function goUp() {
        if (!atRoot)
            enterFolder(Library.parentOf(folderPath))
    }
    function fileName(path) {
        const parts = ("" + path).split("/")
        return parts[parts.length - 1]
    }

    // ---- Navigation column ------------------------------------------------
    Rectangle {
        id: nav
        width: 214
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        color: Theme.sidebarBg
        border.width: 0
        bottomLeftRadius: 12
        clip: true

        Rectangle {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 1
            color: Theme.separator
        }

        Column {
            x: 12
            y: 18
            width: parent.width - 24
            spacing: 3

            // Brand row.
            Row {
                x: 6
                spacing: 9
                Rectangle {
                    width: 28
                    height: 28
                    radius: 7
                    gradient: Gradient {
                        GradientStop { position: 0; color: "#3aa0ff" }
                        GradientStop { position: 1; color: "#0a5cff" }
                    }
                    Icon { anchors.centerIn: parent; name: "play"; size: 15; color: "#ffffff" }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0
                    Text { text: "Nyshale Videos"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Bold }
                    Text { text: "Version 0.2.1 · IINA-inspired"; color: Theme.text3; font.family: Theme.fontFamily; font.pixelSize: 10 }
                }
            }

            Item { width: 1; height: 8 }

            NavItem { icon: "home"; label: "Welcome"; selected: root.section === "welcome"; onClicked: root.section = "welcome" }
            NavItem { icon: "history"; label: "History"; badge: root.historyItems.length > 0 ? "" + root.historyItems.length : ""; selected: root.section === "history"; onClicked: root.section = "history" }
            NavItem { icon: "folder-open"; label: "Open File…"; onClicked: Ui.openFileRequested() }
            NavItem { icon: "globe"; label: "Open URL…"; onClicked: Ui.urlDialogRequested() }
            NavItem { icon: "keyboard"; label: "Shortcuts"; onClicked: Ui.shortcutsOpen = true }

            Item { width: 1; height: 8 }
            Rectangle { width: parent.width; height: 1; color: Theme.separator }
            Item { width: 1; height: 4 }

            Text {
                x: 8
                text: "LIBRARY"
                color: Theme.text3
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
                font.letterSpacing: 0.8
            }
            NavItem {
                icon: "folder"
                label: "Videos"
                selected: root.section === "welcome" && !root.atRoot
                onClicked: {
                    root.section = "welcome"
                    root.enterFolder(Library.videosFolder)
                }
            }
            Repeater {
                model: root.folders.slice(0, 5)
                NavItem {
                    icon: "folder"
                    label: modelData.name + " (" + modelData.count + ")"
                    selected: root.section === "welcome" && root.folderPath === modelData.path
                    onClicked: {
                        root.section = "welcome"
                        root.enterFolder(modelData.path)
                    }
                }
            }
        }

        // Bottom actions.
        Column {
            x: 12
            width: parent.width - 24
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 14
            spacing: 3
            NavItem { icon: "gear"; label: "Settings…"; onClicked: Ui.openSettings("general") }
            Text {
                x: 8
                text: "GPL-3.0-or-later · no telemetry"
                color: Theme.text3
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }
        }
    }

    // ---- Content ----------------------------------------------------------
    Item {
        anchors.left: nav.right
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        // Welcome / library.
        ScrollView {
            id: welcomeScroll
            visible: root.section === "welcome"
            anchors.fill: parent
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            Column {
                x: 32
                width: welcomeScroll.availableWidth - 64
                spacing: 16

                Item { width: 1; height: 8 }

                // Greeting / breadcrumb.
                Row {
                    width: parent.width
                    spacing: 10

                    Column {
                        spacing: 3
                        Row {
                            spacing: 6
                            visible: !root.atRoot
                            Rectangle {
                                width: 24
                                height: 24
                                radius: 12
                                color: backArea.containsMouse ? Theme.rowHover : (Theme.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05))
                                Icon { anchors.centerIn: parent; name: "chevron-left"; size: 15; color: Theme.text }
                                MouseArea {
                                    id: backArea
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.goUp()
                                }
                            }
                        }
                        Text {
                            text: root.atRoot ? "Welcome to Nyshale Videos" : Library.nameOf(root.folderPath)
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: 25
                            font.weight: Font.Bold
                        }
                        Text {
                            text: root.atRoot
                                  ? "Play films, clips and music with a libmpv engine and an interface inspired by IINA."
                                  : (Library.placeOf(root.folderPath) + " · " + root.videos.length + (root.videos.length === 1 ? " video" : " videos"))
                            color: Theme.text2
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }
                    }
                }

                // Quick actions.
                Flow {
                    width: parent.width
                    spacing: 9

                    ActionButton { icon: "folder-open"; label: "Open File…"; primary: true; onClicked: Ui.openFileRequested() }
                    ActionButton { icon: "globe"; label: "Open URL…"; onClicked: Ui.urlDialogRequested() }
                    ActionButton { icon: "folder"; label: "Open Folder…"; onClicked: Ui.openFolderRequested() }
                    ActionButton { icon: "playlist"; label: "Open Playlist…"; onClicked: Ui.addFilesRequested() }
                    ActionButton { icon: "gear"; label: "Settings…"; onClicked: Ui.openSettings("general") }
                    ActionButton { icon: "keyboard"; label: "Shortcuts"; onClicked: Ui.shortcutsOpen = true }
                }

                // Continue watching.
                Column {
                    visible: root.recentPaths.length > 0
                    width: parent.width
                    spacing: 10

                    Row {
                        spacing: 8
                        Icon { name: "clock"; size: 15; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Continue Watching"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                    }
                    Flow {
                        width: parent.width
                        spacing: 14
                        Repeater {
                            model: root.recentPaths
                            VideoCard {
                                width: 204
                                path: modelData
                                title: Library.nameOf(modelData)
                                subtitle: {
                                    const watched = Positions.revision >= 0 ? Positions.watched(modelData) : false
                                    return watched ? "Watched" : Library.parentOf(modelData).split("/").pop()
                                }
                                progress: {
                                    return Positions.revision >= 0 ? Positions.progress(modelData) : 0
                                }
                                watched: {
                                    return Positions.revision >= 0 ? Positions.watched(modelData) : false
                                }
                                onActivated: Player.open(modelData)
                                onRemoveRequested: Positions.setWatched(modelData, false)
                            }
                        }
                    }
                }

                // Folders in this folder.
                Column {
                    visible: root.folders.length > 0
                    width: parent.width
                    spacing: 10

                    Row {
                        spacing: 8
                        Icon { name: "folder"; size: 15; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Folders"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                    }
                    Flow {
                        width: parent.width
                        spacing: 10
                        Repeater {
                            model: root.folders
                            Rectangle {
                                width: 196
                                height: 62
                                radius: 10
                                color: folderMouse.containsMouse ? Theme.rowHover : Theme.cardBg
                                border.width: 1
                                border.color: Theme.cardBorder
                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 12
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 10
                                    Rectangle {
                                        width: 34
                                        height: 34
                                        radius: 8
                                        color: Theme.accentSoft
                                        anchors.verticalCenter: parent.verticalCenter
                                        Icon { anchors.centerIn: parent; name: "folder"; size: 18; color: Theme.accent }
                                    }
                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        width: parent.width - 54
                                        spacing: 2
                                        Text { width: parent.width; text: modelData.name; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold; elide: Text.ElideMiddle }
                                        Text { text: modelData.count + (modelData.count === 1 ? " video" : " videos"); color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 10 }
                                    }
                                }
                                MouseArea {
                                    id: folderMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.enterFolder(modelData.path)
                                }
                            }
                        }
                    }
                }

                // Videos in this folder.
                Column {
                    visible: root.videos.length > 0
                    width: parent.width
                    spacing: 10

                    Row {
                        spacing: 8
                        Icon { name: "movie"; size: 15; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.atRoot ? "In your Videos folder" : "Videos"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: 15
                            font.weight: Font.DemiBold
                        }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: root.videos.length + (root.videos.length === 1 ? " file" : " files"); color: Theme.text3; font.family: Theme.fontFamily; font.pixelSize: 12 }
                        Item { width: 1 }
                        Item { width: 1 }
                    }
                    Flow {
                        width: parent.width
                        spacing: 14
                        Repeater {
                            model: root.videos
                            VideoCard {
                                width: 204
                                path: modelData
                                title: Library.nameOf(modelData)
                                subtitle: root.fileName(modelData)
                                progress: {
                                    return Positions.revision >= 0 ? Positions.progress(modelData) : 0
                                }
                                watched: {
                                    return Positions.revision >= 0 ? Positions.watched(modelData) : false
                                }
                                onActivated: Player.open(modelData)
                                onRemoveRequested: Positions.setWatched(modelData, false)
                            }
                        }
                    }
                }

                // Empty state.
                Rectangle {
                    visible: root.videos.length === 0 && root.folders.length === 0 && root.recentPaths.length === 0
                    width: parent.width
                    height: 220
                    radius: 14
                    color: "transparent"
                    border.width: 1.5
                    border.color: Theme.cardBorder
                    Column {
                        anchors.centerIn: parent
                        spacing: 10
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "movie"; size: 38; color: Theme.text3 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Nothing to watch here yet"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Drop a video anywhere in this window, or open a file or link above."; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                        ActionButton { icon: "folder-open"; label: "Choose a Video…"; primary: true; anchors.horizontalCenter: parent.horizontalCenter; onClicked: Ui.openFileRequested() }
                    }
                }

                Item { width: 1; height: 24 }
            }
        }

        // History.
        ScrollView {
            id: historyScroll
            visible: root.section === "history"
            anchors.fill: parent
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            Column {
                x: 32
                width: historyScroll.availableWidth - 64
                spacing: 12

                Item { width: 1; height: 8 }

                RowLayout {
                    width: parent.width
                    spacing: 10
                    Column {
                        spacing: 3
                        Text { text: "Playback History"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 25; font.weight: Font.Bold }
                        Text { text: "Kept privately on this PC in ~/.local/share/nyshale-videos/positions.json"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    }
                    Item { Layout.fillWidth: true }
                    ActionButton {
                        visible: root.historyItems.length > 0
                        icon: "trash"
                        label: "Clear History"
                        onClicked: Positions.clearHistory()
                    }
                }

                Repeater {
                    model: root.historyItems

                    Rectangle {
                        width: parent.width
                        height: 84
                        radius: 12
                        color: Theme.cardBg
                        border.width: 1
                        border.color: Theme.cardBorder

                        readonly property bool watched: modelData.watched === true
                        readonly property bool missing: modelData.exists === false

                        // Small cover.
                        Rectangle {
                            id: thumbBox
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            width: 100
                            height: 58
                            radius: 8
                            color: Theme.dark ? "#262b36" : "#e7ebf3"
                            clip: true
                            Icon { anchors.centerIn: parent; name: "movie"; size: 20; color: Theme.text3 }
                            Text {
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 4
                                horizontalAlignment: Text.AlignRight
                                text: Theme.time(modelData.duration)
                                color: Theme.text2
                                font.family: Theme.fontFamily
                                font.pixelSize: 9
                            }
                        }

                        Column {
                            x: 128
                            width: parent.width - 128 - 190
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 4
                            Text {
                                width: parent.width
                                text: modelData.title + (parent.parent.missing ? "  (missing)" : "")
                                color: parent.parent.missing ? Theme.text3 : Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                elide: Text.ElideMiddle
                            }
                            Text {
                                width: parent.width
                                text: modelData.fileName + " · " + Theme.dayTime(modelData.at)
                                color: Theme.text2
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                elide: Text.ElideMiddle
                            }
                            Row {
                                spacing: 8
                                Rectangle {
                                    width: 170
                                    height: 4
                                    radius: 2
                                    color: Theme.sliderTrack
                                    anchors.verticalCenter: parent.verticalCenter
                                    Rectangle {
                                        width: parent.width * Math.max(0, Math.min(1, Number(modelData.progress) || 0))
                                        height: parent.height
                                        radius: 2
                                        color: parent.parent.parent.parent.parent.watched ? Theme.success : Theme.accent
                                    }
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: parent.parent.parent.watched ? "Watched" : (Theme.time(modelData.position) + " of " + Theme.time(modelData.duration))
                                    color: Theme.text2
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }
                            }
                        }

                        Row {
                            anchors.right: parent.right
                            anchors.rightMargin: 14
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 8

                            Rectangle {
                                visible: !parent.parent.missing
                                height: 30
                                width: resumeRow.implicitWidth + 24
                                radius: 8
                                color: resumeMouse.pressed ? "#0064d2" : (resumeMouse.containsMouse ? Theme.accentHover : Theme.accent)
                                Row {
                                    id: resumeRow
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Icon { name: "play"; size: 13; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: "Resume"; color: "#ffffff"; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                                }
                                MouseArea {
                                    id: resumeMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Player.open(modelData.path)
                                }
                            }
                            IconButton {
                                iconName: "trash"
                                iconSize: 15
                                buttonSize: 30
                                iconColor: Theme.text2
                                hoverColor: Theme.rowHover
                                tip: "Remove from history"
                                onClicked: Positions.removeHistory(modelData.path)
                            }
                        }
                    }
                }

                // Empty history.
                Item {
                    visible: root.historyItems.length === 0
                    width: parent.width
                    height: 200
                    Column {
                        anchors.centerIn: parent
                        spacing: 9
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "history"; size: 36; color: Theme.text3 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "No playback history yet"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Videos you open are listed here so you can pick them up again."; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    }
                }
                Item { width: 1; height: 24 }
            }
        }
    }

    // ---- Inline components ------------------------------------------------
    component ActionButton: Rectangle {
        id: ab
        property string icon: "folder"
        property string label: "Open"
        property bool primary: false
        signal clicked()

        width: abRow.implicitWidth + 26
        height: 34
        radius: 9
        color: primary ? (abMouse.pressed ? "#0064d2" : (abMouse.containsMouse ? Theme.accentHover : Theme.accent))
                      : (abMouse.pressed ? Theme.rowHover : (abMouse.containsMouse ? Theme.rowHover : Theme.cardBg))
        border.width: primary ? 0 : 1
        border.color: Theme.cardBorder

        Row {
            id: abRow
            anchors.centerIn: parent
            spacing: 7
            Icon { name: ab.icon; size: 15; color: ab.primary ? "#ffffff" : Theme.text; anchors.verticalCenter: parent.verticalCenter }
            Text { anchors.verticalCenter: parent.verticalCenter; text: ab.label; color: ab.primary ? "#ffffff" : Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: ab.primary ? Font.DemiBold : Font.Medium }
        }
        MouseArea {
            id: abMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ab.clicked()
        }
    }

    component NavItem: Rectangle {
        id: ni
        property string icon: "home"
        property string label: "Welcome"
        property string badge: ""
        property bool selected: false
        signal clicked()

        width: parent ? parent.width : 180
        height: 32
        radius: 8
        color: selected ? Theme.accent : (niMouse.containsMouse ? Theme.rowHover : "transparent")

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 9
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 9
            Icon { name: ni.icon; size: 16; color: ni.selected ? "#ffffff" : Theme.text2; anchors.verticalCenter: parent.verticalCenter }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 20 - (ni.badge.length > 0 ? 26 : 0)
                text: ni.label
                color: ni.selected ? "#ffffff" : Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 12
                font.weight: ni.selected ? Font.DemiBold : Font.Normal
                elide: Text.ElideRight
            }
            Text {
                visible: ni.badge.length > 0
                anchors.verticalCenter: parent.verticalCenter
                text: ni.badge
                color: ni.selected ? "#ffffff" : Theme.text3
                font.family: Theme.fontFamily
                font.pixelSize: 10
            }
        }
        MouseArea {
            id: niMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ni.clicked()
        }
    }
}
