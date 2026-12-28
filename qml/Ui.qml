pragma Singleton
import QtQuick

// Interface state shared by the window, the picture stage, the sidebars and
// the overlays: which panels are open, the current tabs, and the little OSD
// and toast messages. Keeping it here avoids threading a dozen signals
// through every component.
QtObject {
    id: ui

    // Right sidebar (IINA 1.5's Layout / Video / Audio / Subtitles tabs).
    property bool rightOpen: Prefs.settings["rightSidebarOpen"] !== false
    property string rightTab: Prefs.settings["rightSidebarTab"] || "layout"
    onRightOpenChanged: if (!demoMode) Prefs.setValue("rightSidebarOpen", rightOpen)
    onRightTabChanged: if (!demoMode) Prefs.setValue("rightSidebarTab", rightTab)

    // Left sidebar: playlist, chapters or plugins (or history when nothing plays).
    property bool leftOpen: Prefs.settings["leftSidebarOpen"] === true
    property string leftTab: Prefs.settings["leftSidebarTab"] || "playlist"
    onLeftOpenChanged: if (!demoMode) Prefs.setValue("leftSidebarOpen", leftOpen)
    onLeftTabChanged: if (!demoMode) Prefs.setValue("leftSidebarTab", leftTab)

    // The docked inspector column (Jump / Playback Info / Filters / History).
    property bool inspectorOpen: false
    property string inspectorMode: "jump"

    // Alternate presentations.
    property bool musicMode: false
    property bool miniMode: false
    property bool pip: false
    property bool fullscreen: false

    // Settings window.
    property bool settingsOpen: false
    property string settingsCategory: "video"
    property string settingsSearch: ""

    // Context menu on the picture.
    property bool contextMenuOpen: false
    property real contextMenuX: 100
    property real contextMenuY: 100

    // Online subtitle search sheet.
    property bool subtitleSearchOpen: false

    // Open URL sheet.
    property bool urlDialogOpen: false

    // Shortcuts cheat sheet.
    property bool shortcutsOpen: false

    // Preview / snapshot mode: keep the controls on screen, no auto-hide.
    property bool demoMode: false

    // On-screen display message ("Volume 80%", "Speed 1.5×").
    property bool osdVisible: false
    property string osdText: ""
    property string osdIcon: ""
    // 0..1 for the progress bar under the text, or -1 for no bar.
    property real osdValue: -1

    property Timer osdTimer: Timer {
        interval: 1500
        onTriggered: ui.osdVisible = false
    }

    // A toast at the foot of the picture (resume offer, notices).
    property bool toastVisible: false
    property string toastText: ""
    property string toastAction: ""
    property string toastActionKind: ""
    property Timer toastTimer: Timer {
        interval: 6000
        onTriggered: ui.toastVisible = false
    }

    signal fullscreenRequested()
    signal fitWindowRequested()
    signal openFileRequested()
    signal addFilesRequested()
    signal openFolderRequested()
    signal openSubtitleFileRequested()
    signal openAudioFileRequested()
    signal openConfigFolderRequested()
    signal openPluginFolderRequested()
    signal openSubtitlesFolderRequested()
    signal clearCacheRequested()
    signal pipRequested()
    signal minimizeRequested()
    signal closeRequested()
    signal urlDialogRequested()
    signal urlOpenRequested(string url)

    function toggleRight() {
        rightOpen = !rightOpen
    }

    function openRight(tab) {
        rightOpen = true
        if (tab)
            rightTab = tab
        inspectorOpen = false
    }

    function toggleLeft(tab) {
        if (leftOpen && (!tab || leftTab === tab)) {
            leftOpen = false
        } else {
            leftOpen = true
            if (tab)
                leftTab = tab
            inspectorOpen = false
        }
    }

    function openLeft(tab) {
        leftOpen = true
        if (tab)
            leftTab = tab
        inspectorOpen = false
    }

    function openInspector(mode) {
        inspectorOpen = true
        if (mode)
            inspectorMode = mode
        leftOpen = false
    }

    function toggleInspector(mode) {
        if (inspectorOpen && (!mode || inspectorMode === mode)) {
            inspectorOpen = false
        } else {
            openInspector(mode || inspectorMode)
        }
    }

    function openSettings(category) {
        settingsOpen = true
        settingsSearch = ""
        if (category)
            settingsCategory = category
    }

    function closeSettings() {
        settingsOpen = false
    }

    function toggleFullscreen() {
        fullscreenRequested()
    }

    function togglePip() {
        pipRequested()
    }

    function toggleMusicMode() {
        if (!musicMode && Prefs.settings["pluginMusicMode"] === false) {
            osd("Music Mode is switched off in Plugins", "music", -1)
            return
        }
        musicMode = !musicMode
        if (musicMode) {
            miniMode = false
            rightOpen = false
            leftOpen = false
            inspectorOpen = false
        }
    }

    function toggleMiniMode() {
        miniMode = !miniMode
        if (miniMode) {
            musicMode = false
            rightOpen = false
            leftOpen = false
            inspectorOpen = false
        }
    }

    function osd(text, icon, value) {
        if (!Prefs.settings["showOsd"] && !demoMode)
            return
        osdText = text
        osdIcon = icon || ""
        osdValue = value === undefined ? -1 : value
        osdVisible = true
        if (demoMode)
            osdTimer.stop()
        else
            osdTimer.restart()
    }

    function toast(text, action, kind) {
        toastText = text
        toastAction = action || ""
        toastActionKind = kind || ""
        toastVisible = true
        toastTimer.restart()
    }

    function hideToast() {
        toastVisible = false
    }

    function openSubtitleSearch() {
        subtitleSearchOpen = true
        rightOpen = false
    }

    // Applies a headless preview scene (see main.cpp / README snapshots).
    function applyPreview(scene) {
        demoMode = true
        const s = scene || ""
        rightOpen = false
        leftOpen = false
        inspectorOpen = false
        musicMode = false
        miniMode = false
        settingsOpen = false
        contextMenuOpen = false
        subtitleSearchOpen = false
        urlDialogOpen = false
        shortcutsOpen = false
        if (s === "layout") {
            rightOpen = true
            rightTab = "layout"
        } else if (s === "video" || s === "docked" || s === "audio" || s === "subtitles") {
            const tab = s === "docked" ? "video" : s
            rightOpen = true
            rightTab = tab
            if (s === "docked")
                inspectorOpen = true
                inspectorMode = "jump"
        } else if (s === "inspector" || s === "info" || s === "filters") {
            inspectorOpen = true
            inspectorMode = s === "info" ? "info" : (s === "filters" ? "filters" : "jump")
        } else if (s === "playlist") {
            leftOpen = true
            leftTab = "playlist"
        } else if (s === "chapters") {
            leftOpen = true
            leftTab = "chapters"
        } else if (s === "plugins") {
            leftOpen = true
            leftTab = "plugins"
        } else if (s === "history") {
            inspectorOpen = true
            inspectorMode = "history"
        } else if (s === "music") {
            musicMode = true
        } else if (s === "mini") {
            miniMode = true
        } else if (s === "context") {
            contextMenuOpen = true
            contextMenuX = 520
            contextMenuY = 260
        } else if (s === "osd") {
            osd("Volume 80%", "volume", 0.8)
        } else if (s === "subtitlesearch") {
            subtitleSearchOpen = true
        } else if (s === "openurl") {
            urlDialogOpen = true
        } else if (s === "shortcuts") {
            shortcutsOpen = true
        } else if (s.startsWith("settings")) {
            settingsOpen = true
            const parts = s.split("-")
            settingsCategory = parts.length > 1 ? parts[1] : "video"
            if (parts.length > 2)
                settingsSearch = parts.slice(2).join(" ")
        }
    }
}
