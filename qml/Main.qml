import QtQuick
import QtQuick.Controls
import QtQuick.Dialogs
import QtQuick.Layouts
import QtQuick.Window

// Nyshale Videos: the window. It shows the welcome library when nothing is
// playing and the picture with its IINA-inspired chrome while a video is
// open. Layouts:
//   - floating: title bar across the top, picture edge to edge, floating
//     glass sidebars over the picture (the default, as in IINA 1.5)
//   - docked:   inspector | title bar + picture | settings sidebar
//   - music:    title bar + Music Mode
//   - full screen, picture in picture, mini player
// Sheets (Settings, online subtitles, Open URL, shortcuts, context menu)
// float above everything.
Window {
    id: window

    width: 1360
    height: 800
    minimumWidth: 760
    minimumHeight: 480
    visible: true
    color: "transparent"
    flags: Qt.Window | Qt.FramelessWindowHint
    title: window.showPlayer ? Player.fileName + " — Nyshale Videos" : "Nyshale Videos"

    // ---- Preview scenes for headless snapshots ---------------------------
    readonly property string previewScene: VideosApp.previewScene
    property bool forceWelcome: false

    // ---- State -----------------------------------------------------------
    property string errorText: ""
    property bool wasMaximized: false
    property real normalWidth: 1360
    property real normalHeight: 800

    readonly property bool watching: Player.path.length > 0
    readonly property bool showPlayer: watching && !forceWelcome
    readonly property bool dockedLayout: showPlayer && Ui.inspectorOpen && !Ui.fullscreen && !Ui.pip && !Ui.musicMode && !Ui.miniMode
    readonly property bool titleBarVisible: showPlayer ? (!Ui.fullscreen && !Ui.pip) : !Ui.pip
    readonly property real sideWidth: Math.max(300, Math.min(480, Number(Prefs.settings["sidebarWidth"] || 352)))
    readonly property real leftColWidth: dockedLayout ? Theme.inspectorWidth : 0
    readonly property real rightColWidth: dockedLayout && Ui.rightOpen ? sideWidth : 0
    readonly property bool floatingSidebars: !dockedLayout && !Ui.pip
    readonly property bool rightFloating: showPlayer && Ui.rightOpen && floatingSidebars && !Ui.musicMode && !Ui.miniMode && !forceWelcome
    readonly property string settingsSide: Prefs.settings["settingsSide"] || "right"
    readonly property bool playlistFloating: showPlayer && Ui.leftOpen && floatingSidebars && !Ui.miniMode && !forceWelcome
    readonly property string playlistSide: Ui.leftTab === "plugins" ? (Prefs.settings["pluginsSide"] || "left") : (Prefs.settings["playlistSide"] || "left")
    readonly property real insetLeft: (rightFloating && settingsSide === "left" ? sideWidth + 28 : 0) + (playlistFloating && playlistSide === "left" ? 356 : 0)
    readonly property real insetRight: (rightFloating && settingsSide === "right" ? sideWidth + 28 : 0) + (playlistFloating && playlistSide === "right" ? 356 : 0)
    readonly property real windowRadius: Ui.fullscreen || Ui.pip ? 0 : 12
    readonly property bool watchKeys: showPlayer && !Ui.settingsOpen && !Ui.subtitleSearchOpen && !Ui.urlDialogOpen && !Ui.shortcutsOpen && !Ui.pip
    readonly property bool anySheet: Ui.settingsOpen || Ui.subtitleSearchOpen || Ui.urlDialogOpen || Ui.shortcutsOpen || Ui.contextMenuOpen

    // ---- Window actions --------------------------------------------------
    function toggleFullscreen() {
        if (!showPlayer)
            return
        if (Ui.pip)
            leavePip()
        Ui.fullscreen = !Ui.fullscreen
        if (Ui.fullscreen) {
            wasMaximized = visibility === Window.Maximized
            showFullScreen()
        } else {
            if (wasMaximized)
                showMaximized()
            else
                showNormal()
        }
    }

    function enterPip() {
        if (!watching)
            return
        wasMaximized = visibility === Window.Maximized
        if (Ui.fullscreen) {
            Ui.fullscreen = false
            showNormal()
        } else if (visibility !== Window.Windowed) {
            showNormal()
        }
        normalWidth = width
        normalHeight = height
        const aspect = Player.videoWidth > 0 && Player.videoHeight > 0 ? Player.videoWidth / Player.videoHeight : 16 / 9
        const size = aspect >= 1 ? Qt.size(420, Math.round(420 / aspect)) : Qt.size(Math.round(340 * aspect), 340)
        Ui.pip = true
        minimumWidth = 200
        minimumHeight = 112
        width = size.width
        height = size.height
        VideosApp.enterPictureInPicture(size)
    }

    function leavePip() {
        Ui.pip = false
        VideosApp.leavePictureInPicture(Qt.size(1360, 800))
        minimumWidth = 760
        minimumHeight = 480
        width = normalWidth
        height = normalHeight
        if (wasMaximized)
            showMaximized()
        else
            showNormal()
    }

    function togglePip() {
        if (Ui.pip)
            leavePip()
        else
            enterPip()
    }

    function fitWindowToVideo() {
        if (!watching || Player.videoWidth <= 0 || Player.videoHeight <= 0 || Ui.fullscreen || Ui.pip)
            return
        const ratio = Player.videoHeight / Player.videoWidth
        const maxW = screen ? Math.max(900, screen.desktopAvailableWidth * 0.9) : 1600
        const w = Math.round(Math.min(Math.max(760, width), maxW))
        const h = Math.round(w * ratio) + (titleBarVisible ? Theme.titlebarHeight : 0)
        width = w
        height = Math.max(480, h)
        Ui.osd("Window fitted to " + Player.videoWidth + "×" + Player.videoHeight, "fit-window", -1)
    }

    function applyScene(scene) {
        if (!scene || scene.length === 0)
            return
        Ui.applyPreview(scene)
        if (scene === "welcome") {
            forceWelcome = true
            width = 1200
            height = 760
        } else if (scene === "music") {
            width = 1280
            height = 720
        } else if (scene === "mini") {
            width = 760
            height = 440
        } else if (scene === "docked" || scene === "video") {
            width = 1360
            height = 760
        } else if (scene === "pip") {
            Ui.pip = true
            width = 480
            height = 300
        } else {
            width = 1360
            height = 800
        }
    }

    Component.onCompleted: applyScene(previewScene)

    // Pause the picture while minimised when asked in General settings.
    onVisibilityChanged: {
        if (visibility === Window.Minimized && Prefs.settings["pauseOnMinimize"] === true && Player.playing)
            Player.pause()
    }

    // ---- Connections -----------------------------------------------------
    Connections {
        target: Player
        function onFailed(message) {
            window.errorText = message
            Ui.toast(message, "", "notice")
        }
        function onFileChanged() {
            window.errorText = ""
        }
        function onNotice(text) {
            Ui.toast(text, "", "notice")
        }
    }

    Connections {
        target: Ui
        function onFullscreenRequested() { window.toggleFullscreen() }
        function onPipRequested() { window.togglePip() }
        function onMinimizeRequested() { window.showMinimized() }
        function onCloseRequested() { window.close() }
        function onFitWindowRequested() { window.fitWindowToVideo() }
        function onOpenFileRequested() { openDialog.open() }
        function onAddFilesRequested() { addDialog.open() }
        function onOpenFolderRequested() { folderDialog.open() }
        function onOpenSubtitleFileRequested() { subtitleDialog.open() }
        function onOpenAudioFileRequested() { audioDialog.open() }
        function onOpenConfigFolderRequested() { VideosApp.openConfigFolder() }
        function onOpenPluginFolderRequested() { VideosApp.openPluginFolder() }
        function onOpenSubtitlesFolderRequested() { VideosApp.openSubtitlesFolder() }
        function onClearCacheRequested() {
            VideosApp.clearCache()
            Ui.osd("Thumbnail cache cleared", "trash", -1)
        }
        function onUrlDialogRequested() { Ui.urlDialogOpen = true }
        function onUrlOpenRequested(url) { Player.open(url) }
    }

    // ---- The window content ----------------------------------------------
    Rectangle {
        id: rootRect
        anchors.fill: parent
        radius: window.windowRadius
        color: Theme.windowBg

        Item {
            id: playerArea
            anchors.fill: parent

            // ---- Welcome library -----------------------------------------
            WelcomeView {
                id: welcome
                visible: !window.showPlayer
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: titleBar.visible && !window.showPlayer ? titleBar.bottom : parent.top
                anchors.bottom: parent.bottom
            }

            // ---- Picture stage -------------------------------------------
            Stage {
                id: stage
                visible: window.showPlayer && !Ui.musicMode && !window.forceWelcome
                windowRef: window
                errorText: window.errorText
                x: window.leftColWidth
                y: window.titleBarVisible ? titleBar.height : 0
                width: playerArea.width - window.leftColWidth - window.rightColWidth
                height: playerArea.height - y
                insetLeft: window.insetLeft
                insetRight: window.insetRight
                controlsAllowed: !Ui.musicMode && !Ui.miniMode
                cornerRadius: Ui.fullscreen ? 0 : 12
                roundTopLeft: Ui.pip
                roundTopRight: Ui.pip
                roundBottomLeft: !window.dockedLayout
                roundBottomRight: !window.dockedLayout || window.rightColWidth === 0
            }

            // ---- Music Mode ----------------------------------------------
            MusicMode {
                id: musicMode
                visible: window.showPlayer && Ui.musicMode && !window.forceWelcome
                x: 0
                y: window.titleBarVisible ? titleBar.height : 0
                width: parent.width
                height: parent.height - y
            }

            // ---- Docked inspector column ---------------------------------
            LeftInspector {
                id: inspector
                visible: window.dockedLayout
                x: 0
                y: 0
                width: Theme.inspectorWidth
                height: parent.height
                z: 20
            }

            // ---- Settings sidebar (floating glass or docked column) ------
            RightSidebar {
                id: rightSidebar
                visible: window.showPlayer && Ui.rightOpen && !Ui.pip && !Ui.musicMode && !Ui.miniMode && !window.forceWelcome
                floating: !window.dockedLayout
                panelWidth: window.dockedLayout ? window.rightColWidth : window.sideWidth
                x: window.dockedLayout ? parent.width - width : (window.settingsSide === "left" ? 14 : parent.width - width - 14)
                y: window.dockedLayout ? 0 : ((window.titleBarVisible ? titleBar.height : 0) + 14)
                height: window.dockedLayout ? parent.height : parent.height - y - 14
                z: 30
            }

            // ---- Playlist / Chapters / Plugins sidebar -------------------
            PlaylistSidebar {
                id: playlistSidebar
                visible: window.playlistFloating
                x: window.playlistSide === "left" ? 14 : parent.width - width - 14
                y: (window.titleBarVisible ? titleBar.height : 0) + 14
                height: parent.height - y - 14
                z: 30
            }

            // ---- Title bar ------------------------------------------------
            TitleBar {
                id: titleBar
                visible: window.titleBarVisible
                z: 40
                windowRef: window
                x: window.dockedLayout ? window.leftColWidth : 0
                y: 0
                width: parent.width - x - (window.dockedLayout ? window.rightColWidth : 0)
                title: window.showPlayer ? Player.fileName : "Nyshale Videos"
                watching: window.showPlayer
                showToggles: window.showPlayer && !Ui.pip
                showSidebarToggle: !Ui.musicMode && !Ui.miniMode
                showInspectorToggle: !Ui.musicMode && !Ui.miniMode
                showPlaylistToggle: true
                sidebarOpen: Ui.rightOpen
                inspectorOpen: Ui.inspectorOpen
                playlistOpen: Ui.leftOpen
                roundTopLeft: !window.dockedLayout
                roundTopRight: !window.dockedLayout || window.rightColWidth === 0
            }
        }

        // ---- Sheets and overlays over everything -------------------------
        ContextMenu { z: 80 }
        SettingsOverlay {
            visible: Ui.settingsOpen
            z: 85
        }
        OnlineSubtitlesDialog { z: 90 }
        UrlDialog { z: 92 }
        ShortcutsOverlay { z: 94 }

        // ---- Drag and drop -----------------------------------------------
        Rectangle {
            visible: rootDrop.containsDrag
            anchors.fill: parent
            radius: 12
            color: Qt.rgba(0.0392, 0.5176, 1, 0.14)
            border.width: 2
            border.color: Theme.accent
            z: 60
            Text {
                anchors.centerIn: parent
                text: "Drop to play"
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 22
                font.weight: Font.Bold
            }
        }
        DropArea {
            id: rootDrop
            anchors.fill: parent
            z: 61
            onDropped: drop => {
                if (!drop.hasUrls || drop.urls.length === 0)
                    return
                const paths = []
                for (let i = 0; i < drop.urls.length; ++i)
                    paths.push(Library.pathFromUrl(drop.urls[i]))
                if (paths.length === 1 && /\.(srt|ass|ssa|vtt|sub)$/i.test(paths[0])) {
                    Player.addSubtitleFile(paths[0])
                    drop.accept()
                    return
                }
                Player.openFiles(paths)
                drop.accept()
            }
        }

        // ---- Resize handles along the window edges -----------------------
        MouseArea {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 4
            z: 500
            cursorShape: Qt.SizeHorCursor
            enabled: !Ui.fullscreen && !Ui.pip
            onPressed: window.startSystemResize(Qt.LeftEdge)
        }
        MouseArea {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: 4
            z: 500
            cursorShape: Qt.SizeHorCursor
            enabled: !Ui.fullscreen && !Ui.pip
            onPressed: window.startSystemResize(Qt.RightEdge)
        }
        MouseArea {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 4
            z: 500
            cursorShape: Qt.SizeVerCursor
            enabled: !Ui.fullscreen && !Ui.pip
            onPressed: window.startSystemResize(Qt.BottomEdge)
        }
        MouseArea {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 4
            z: 500
            cursorShape: Qt.SizeVerCursor
            enabled: !Ui.fullscreen && !Ui.pip
            onPressed: window.startSystemResize(Qt.TopEdge)
        }
        MouseArea {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: 12
            height: 12
            z: 501
            cursorShape: Qt.SizeFDiagCursor
            enabled: !Ui.fullscreen && !Ui.pip
            onPressed: window.startSystemResize(Qt.RightEdge | Qt.BottomEdge)
        }
    }

    // ---- File dialogs ------------------------------------------------------
    FileDialog {
        id: openDialog
        title: "Open a video"
        fileMode: FileDialog.OpenFile
        currentFolder: Library.videosFolder
        nameFilters: [
            "Videos (*.mp4 *.m4v *.mkv *.webm *.mov *.avi *.wmv *.asf *.flv *.mpg *.mpeg *.ts *.m2ts *.mts *.3gp *.ogv *.ogm *.vob)",
            "Audio (*.mp3 *.m4a *.aac *.flac *.ogg *.opus *.wav *.ac3 *.dts)",
            "All files (*)"
        ]
        onAccepted: Player.open(Library.pathFromUrl(selectedFile))
    }
    FileDialog {
        id: addDialog
        title: "Add to playlist"
        fileMode: FileDialog.OpenFiles
        currentFolder: Library.videosFolder
        nameFilters: [
            "Videos (*.mp4 *.m4v *.mkv *.webm *.mov *.avi *.wmv *.asf *.flv *.mpg *.mpeg *.ts *.m2ts *.mts *.3gp *.ogv *.ogm *.vob)",
            "All files (*)"
        ]
        onAccepted: {
            const paths = []
            for (let i = 0; i < selectedFiles.length; ++i)
                paths.push(Library.pathFromUrl(selectedFiles[i]))
            Player.appendFiles(paths)
        }
    }
    FileDialog {
        id: subtitleDialog
        title: "Load an external subtitle"
        fileMode: FileDialog.OpenFile
        currentFolder: Player.folder.length > 0 ? Player.folder : Library.videosFolder
        nameFilters: ["Subtitles (*.srt *.ass *.ssa *.vtt *.sub)", "All files (*)"]
        onAccepted: Player.addSubtitleFile(Library.pathFromUrl(selectedFile))
    }
    FileDialog {
        id: audioDialog
        title: "Add an external audio track"
        fileMode: FileDialog.OpenFile
        currentFolder: Library.videosFolder
        nameFilters: ["Audio (*.mp3 *.m4a *.aac *.flac *.ogg *.opus *.wav *.ac3 *.dts)", "All files (*)"]
        onAccepted: Player.addAudioFile(Library.pathFromUrl(selectedFile))
    }
    FolderDialog {
        id: folderDialog
        title: "Open a folder of videos"
        currentFolder: Library.videosFolder
        onAccepted: {
            const folder = Library.pathFromUrl(selectedFolder)
            const paths = Library.videosIn(folder)
            if (paths.length > 0) {
                Player.openFiles(paths)
            } else if (folder.length > 0 && folder !== Library.videosFolder) {
                welcome.folderPath = folder
                Library.watch(folder)
                Ui.toast("No videos in that folder", "", "notice")
            }
        }
    }

    // ---- Keyboard shortcuts (see Settings › Key Bindings and ?) -----------
    Shortcut { sequence: "Space"; enabled: window.watchKeys && !Ui.musicMode; onActivated: { Player.playPause(); stage.wake() } }
    Shortcut { sequence: "Left"; enabled: window.watchKeys; onActivated: { const d = -(Prefs.settings["seekStep"] || 5); Player.skip(d); stage.wake(); stage.flash((d > 0 ? "+" : "") + d + "s", "speed", -1) } }
    Shortcut { sequence: "Right"; enabled: window.watchKeys; onActivated: { const d = (Prefs.settings["seekStep"] || 5); Player.skip(d); stage.wake(); stage.flash("+" + d + "s", "speed", -1) } }
    Shortcut { sequence: "Alt+Left"; enabled: window.watchKeys; onActivated: { Player.frameStep(-1); stage.wake(); Ui.osd("Frame " + Player.currentFrame, "frame-back", -1) } }
    Shortcut { sequence: "Alt+Right"; enabled: window.watchKeys; onActivated: { Player.frameStep(1); stage.wake(); Ui.osd("Frame " + Player.currentFrame, "frame-forward", -1) } }
    Shortcut { sequence: "Shift+Left"; enabled: window.watchKeys; onActivated: { Player.setOption("sub-seek", -1) } }
    Shortcut { sequence: "Shift+Right"; enabled: window.watchKeys; onActivated: { Player.setOption("sub-seek", 1) } }
    Shortcut { sequence: "Up"; enabled: window.watchKeys; onActivated: { Player.stepVolume(Math.round((Prefs.settings["volumeStep"] || 5) / 5)); stage.wake(); Ui.osd("Volume " + Player.volume + "%", Player.volume === 0 || Player.muted ? "volume-mute" : "volume", Player.volume / 100) } }
    Shortcut { sequence: "Down"; enabled: window.watchKeys; onActivated: { Player.stepVolume(-Math.round((Prefs.settings["volumeStep"] || 5) / 5)); stage.wake(); Ui.osd("Volume " + Player.volume + "%", Player.volume === 0 || Player.muted ? "volume-mute" : "volume", Player.volume / 100) } }
    Shortcut { sequence: "Alt+Up"; enabled: window.watchKeys; onActivated: { Player.volume = Math.min(100, Player.volume + 1); Player.muted = false; stage.wake(); Ui.osd("Volume " + Player.volume + "%", "volume", Player.volume / 100) } }
    Shortcut { sequence: "Alt+Down"; enabled: window.watchKeys; onActivated: { Player.volume = Math.max(0, Player.volume - 1); stage.wake(); Ui.osd("Volume " + Player.volume + "%", "volume", Player.volume / 100) } }
    Shortcut { sequence: "M"; enabled: window.watchKeys; onActivated: { Player.muted = !Player.muted; stage.wake(); Ui.osd(Player.muted ? "Muted" : "Sound on", Player.muted ? "volume-mute" : "volume", Player.muted ? 0 : Player.volume / 100) } }
    Shortcut { sequences: ["F", "F11", "Ctrl+F"]; enabled: window.showPlayer && !window.anySheet; onActivated: window.toggleFullscreen() }
    Shortcut { sequence: "C"; enabled: window.watchKeys; onActivated: {
        if (Player.subtitleTracks.length === 0) { stage.wake(); stage.flash("No subtitles", "subtitles", -1); return }
        Player.cycleSubtitles()
        subtitleNotice.restart()
    } }
    Timer {
        id: subtitleNotice
        interval: 160
        onTriggered: {
            let label = "Subtitles off"
            if (Player.subtitleTrack > 0) {
                for (const t of Player.subtitleTracks) {
                    if (t.id === Player.subtitleTrack)
                        label = t.label
                }
            }
            stage.wake()
            stage.flash(label, "subtitles", -1)
        }
    }
    Shortcut { sequence: "A"; enabled: window.watchKeys; onActivated: {
        if (Player.audioTracks.length === 0) { stage.flash("No audio tracks", "audio", -1); return }
        Player.cycleAudioTracks()
        audioNotice.restart()
    } }
    Timer {
        id: audioNotice
        interval: 160
        onTriggered: {
            let label = "Audio"
            for (const t of Player.audioTracks) {
                if (t.id === Player.audioTrack)
                    label = t.label
            }
            stage.wake()
            stage.flash(label, "audio", -1)
        }
    }
    Shortcut { sequence: "N"; enabled: window.watchKeys && Player.canNext; onActivated: Player.next() }
    Shortcut { sequence: "P"; enabled: window.watchKeys && Player.canPrevious; onActivated: Player.previous() }
    Shortcut { sequence: "["; enabled: window.watchKeys; onActivated: { Player.speed = Math.max(0.25, Player.speed - 0.25); stage.wake(); Ui.osd("Speed " + Theme.speed(Player.speed), "speed", -1) } }
    Shortcut { sequence: "]"; enabled: window.watchKeys; onActivated: { Player.speed = Math.min(16, Player.speed + 0.25); stage.wake(); Ui.osd("Speed " + Theme.speed(Player.speed), "speed", -1) } }
    Shortcut { sequence: "\\"; enabled: window.watchKeys; onActivated: { Player.speed = 1; stage.wake(); Ui.osd("Speed 1×", "speed", -1) } }
    Shortcut { sequence: "L"; enabled: window.watchKeys; onActivated: { Player.loopFile = !Player.loopFile; stage.wake(); Ui.osd(Player.loopFile ? "Loop file on" : "Loop file off", "loop", -1) } }
    Shortcut { sequence: "Shift+L"; enabled: window.watchKeys; onActivated: { Player.loopPlaylist = !Player.loopPlaylist; stage.wake(); Ui.osd(Player.loopPlaylist ? "Loop playlist on" : "Loop playlist off", "loop", -1) } }
    Shortcut { sequence: "Ctrl+S"; enabled: window.watchKeys; onActivated: Player.takeScreenshot() }
    Shortcut { sequence: "S"; enabled: window.watchKeys && !Ui.musicMode && !Ui.miniMode; onActivated: Ui.toggleRight() }
    Shortcut { sequence: "B"; enabled: window.showPlayer && !window.anySheet && !Ui.miniMode; onActivated: Ui.toggleLeft("playlist") }
    Shortcut { sequence: "I"; enabled: window.watchKeys && !Ui.musicMode && !Ui.miniMode; onActivated: Ui.toggleInspector() }
    Shortcut { sequence: "G"; enabled: window.watchKeys && !Ui.musicMode; onActivated: Ui.openSubtitleSearch() }
    Shortcut { sequence: "T"; enabled: window.watchKeys; onActivated: Ui.toggleMusicMode() }
    Shortcut { sequence: "Ctrl+P"; enabled: window.watchKeys; onActivated: Ui.togglePip() }
    Shortcut { sequence: "Ctrl+O"; enabled: !Ui.settingsOpen && !Ui.subtitleSearchOpen && !Ui.urlDialogOpen && !Ui.shortcutsOpen; onActivated: openDialog.open() }
    Shortcut { sequence: "Ctrl+Shift+O"; enabled: !Ui.settingsOpen && !Ui.subtitleSearchOpen && !Ui.urlDialogOpen && !Ui.shortcutsOpen; onActivated: Ui.urlDialogOpen = true }
    Shortcut { sequence: "Ctrl+,"; enabled: !Ui.subtitleSearchOpen && !Ui.urlDialogOpen && !Ui.shortcutsOpen; onActivated: { if (Ui.settingsOpen) Ui.closeSettings(); else Ui.openSettings(Ui.settingsCategory) } }
    Shortcut { sequence: "?"; enabled: !Ui.settingsOpen && !Ui.subtitleSearchOpen && !Ui.urlDialogOpen; onActivated: { Ui.shortcutsOpen = !Ui.shortcutsOpen; Ui.contextMenuOpen = false } }
    Shortcut { sequence: "Escape"; enabled: window.anySheet || Ui.fullscreen || Ui.pip || window.showPlayer; onActivated: {
        if (Ui.contextMenuOpen) { Ui.contextMenuOpen = false }
        else if (Ui.shortcutsOpen) { Ui.shortcutsOpen = false }
        else if (Ui.urlDialogOpen) { Ui.urlDialogOpen = false }
        else if (Ui.subtitleSearchOpen) { Ui.subtitleSearchOpen = false }
        else if (Ui.settingsOpen) { Ui.closeSettings() }
        else if (Ui.pip) { window.leavePip() }
        else if (Ui.fullscreen) { window.toggleFullscreen() }
        else if (Ui.musicMode && window.showPlayer && !Ui.fullscreen) { Ui.musicMode = false }
        else if (window.showPlayer) { Player.close() }
    } }
}
