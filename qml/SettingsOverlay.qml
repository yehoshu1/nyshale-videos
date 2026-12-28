import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// IINA's redesigned Settings window, reproduced as an in-window sheet: a
// dark window with a title and search field at the top of the left sidebar,
// icon categories with sub-items, and grouped cards of rows on the right.
// Every control is wired to Prefs, Player or Positions.
Rectangle {
    id: root

    anchors.fill: parent
    z: 85
    color: Theme.scrim

    // Clicking the scrim closes Settings.
    MouseArea {
        anchors.fill: parent
        onClicked: Ui.closeSettings()
    }

    readonly property var categories: [
        { key: "general", label: "General", icon: "gear", subs: [] },
        { key: "interface", label: "Interface", icon: "window", subs: [
            { label: "Appearance", target: "appearance" },
            { label: "On Screen Controller", target: "osc" },
            { label: "Sidebar", target: "sidebar" }
        ] },
        { key: "video", label: "Video", icon: "landscape", subs: [
            { label: "Decoding", target: "decoding" },
            { label: "Live Text", target: "livetext" },
            { label: "Color and HDR", target: "color" },
            { label: "Picture", target: "picture" }
        ] },
        { key: "audio", label: "Audio", icon: "audio", subs: [
            { label: "Equalizer", target: "equalizer" },
            { label: "Sound", target: "sound" }
        ] },
        { key: "subtitles", label: "Subtitles", icon: "subtitles", subs: [
            { label: "Auto Load", target: "autoload" },
            { label: "ASS Subtitles", target: "ass" },
            { label: "Text Subtitles", target: "textsub" },
            { label: "Position", target: "subpos" },
            { label: "Online Subtitles", target: "onlinesub" },
            { label: "Other", target: "subother" }
        ] },
        { key: "network", label: "Network", icon: "globe", subs: [] },
        { key: "control", label: "Control", icon: "mouse", subs: [] },
        { key: "key", label: "Key Bindings", icon: "keyboard", subs: [] },
        { key: "advanced", label: "Advanced", icon: "rocket", subs: [] },
        { key: "plugins", label: "Plugins", icon: "plugin", subs: [] },
        { key: "utilities", label: "Utilities", icon: "scissors", subs: [] }
    ]

    readonly property var searchIndex: [
        { cat: "general", title: "Resume playback", icon: "play" },
        { cat: "general", title: "Keep playback history", icon: "history" },
        { cat: "interface", title: "Theme (Dark, Light, Auto)", icon: "contrast" },
        { cat: "interface", title: "Liquid Glass (OSD, OSC, Sidebar)", icon: "glass-layers" },
        { cat: "interface", title: "Compact Interface", icon: "layout-lines" },
        { cat: "interface", title: "On Screen Controller position", icon: "osc-floating" },
        { cat: "interface", title: "Sidebar Position", icon: "sidebar-right" },
        { cat: "video", title: "Number of threads", icon: "chip" },
        { cat: "video", title: "Hardware decoder", icon: "chip" },
        { cat: "video", title: "Load ICC profile", icon: "palette" },
        { cat: "video", title: "Deinterlace", icon: "filter" },
        { cat: "video", title: "Brightness, Contrast, Saturation, Gamma, Hue", icon: "sun" },
        { cat: "video", title: "Screenshot format", icon: "camera" },
        { cat: "audio", title: "Equalizer presets and bands", icon: "eq" },
        { cat: "audio", title: "Audio Delay", icon: "clock" },
        { cat: "subtitles", title: "Auto load subtitles", icon: "subtitles" },
        { cat: "subtitles", title: "Font, Colour, Border Style, Shadow", icon: "text" },
        { cat: "subtitles", title: "Alignment, Margin, Vertical position", icon: "jump" },
        { cat: "subtitles", title: "Online subtitle search (OpenSubtitles)", icon: "globe" },
        { cat: "network", title: "Online subtitle provider", icon: "globe" },
        { cat: "control", title: "Single click, Double click, Scroll wheel", icon: "mouse" },
        { cat: "control", title: "Seek step, Volume step", icon: "keyboard" },
        { cat: "key", title: "Key Bindings and shortcuts", icon: "keyboard" },
        { cat: "advanced", title: "Extra mpv options", icon: "tune" },
        { cat: "advanced", title: "Use mpv configuration and scripts", icon: "rocket" },
        { cat: "plugins", title: "Built-in plugins", icon: "plugin" },
        { cat: "plugins", title: "Plugin folder", icon: "folder-open" },
        { cat: "utilities", title: "Clear thumbnail cache", icon: "trash" },
        { cat: "utilities", title: "Reset playback history and positions", icon: "refresh" },
        { cat: "utilities", title: "Reset all settings", icon: "refresh" }
    ]

    readonly property var searchResults: {
        const q = Ui.settingsSearch.trim().toLowerCase()
        if (q.length === 0)
            return []
        return searchIndex.filter(e => (e.title + " " + e.cat).toLowerCase().indexOf(q) >= 0)
    }

    function categoryLabel(key) {
        for (const c of categories) {
            if (c.key === key)
                return c.label
        }
        return key
    }

    function scrollToSection(key) {
        const col = contentCol
        for (let i = 0; i < col.children.length; ++i) {
            const child = col.children[i]
            if (child.sectionKey === key) {
                const target = Math.max(0, child.y - 10)
                settingsScroll.contentItem.contentY = Math.min(target, Math.max(0, settingsScroll.contentHeight - settingsScroll.height))
                return
            }
        }
    }

    // ---- The Settings window ---------------------------------------------
    Rectangle {
        id: win
        anchors.centerIn: parent
        width: Math.min(980, parent.width - 56)
        height: Math.min(680, parent.height - 48)
        radius: 12
        color: Theme.paneBg
        border.width: 1
        border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.10)
        clip: true

        // Shadow-ish halo around the sheet.
        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            radius: 13
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.35)
            z: -1
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            // Swallow clicks so the scrim below does not close the window.
            onWheel: wheel => wheel.accepted = true
        }

        // ---- Sidebar -----------------------------------------------------
        Rectangle {
            id: sidebar
            width: 236
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            color: Theme.sidebarBg

            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 1
                color: Theme.separator
            }

            // Header: title and close button.
            Item {
                x: 16
                y: 12
                width: sidebar.width - 32
                height: 26

                Text {
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Settings"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.Bold
                }
                IconButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    iconName: "win-close"
                    iconSize: 13
                    buttonSize: 24
                    iconColor: Theme.text2
                    hoverColor: Theme.rowHover
                    tip: "Close settings (Esc)"
                    onClicked: Ui.closeSettings()
                }
            }

            // Search field.
            Rectangle {
                id: searchBox
                x: 16
                y: 42
                width: parent.width - 32
                height: 30
                radius: 15
                color: Theme.dark ? Qt.rgba(0, 0, 0, 0.24) : Qt.rgba(0, 0, 0, 0.07)
                border.width: 1
                border.color: searchInput.activeFocus ? Theme.accent : Qt.rgba(1, 1, 1, 0.10)

                Icon {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    name: "search"
                    size: 14
                    color: Theme.text2
                }
                TextInput {
                    id: searchInput
                    anchors.left: parent.left
                    anchors.leftMargin: 30
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: Ui.settingsSearch
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    selectByMouse: true
                    clip: true
                    onTextEdited: Ui.settingsSearch = text
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: searchInput.text.length === 0
                        text: "Search"
                        color: Theme.text2
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                    }
                    Keys.onEscapePressed: {
                        text = ""
                        Ui.settingsSearch = ""
                        focus = false
                    }
                }
            }

            // Categories and the selected category's sub-items.
            Flickable {
                id: catFlick
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: searchBox.bottom
                anchors.bottom: parent.bottom
                anchors.topMargin: 10
                anchors.bottomMargin: 8
                contentHeight: catCol.height + 16
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: catCol
                    x: 10
                    width: parent.width - 20
                    spacing: 2

                    Repeater {
                        model: root.categories

                        Column {
                            width: catCol.width
                            spacing: 1

                            Rectangle {
                                width: parent.width
                                height: 36
                                radius: 8
                                color: (Ui.settingsCategory === modelData.key && Ui.settingsSearch.length === 0) ? Theme.accent : (catMouse.containsMouse ? Theme.rowHover : "transparent")

                                Row {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 11
                                    anchors.verticalCenter: parent.verticalCenter
                                    spacing: 10
                                    Icon {
                                        name: modelData.icon
                                        size: 17
                                        color: Ui.settingsCategory === modelData.key && Ui.settingsSearch.length === 0 ? "#ffffff" : (Theme.dark ? "#ffffff" : Theme.text)
                                        anchors.verticalCenter: parent.verticalCenter
                                    }
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.label
                                        color: Ui.settingsCategory === modelData.key && Ui.settingsSearch.length === 0 ? "#ffffff" : Theme.text
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 14
                                        font.weight: Font.DemiBold
                                    }
                                }
                                MouseArea {
                                    id: catMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Ui.settingsSearch = ""
                                        Ui.settingsCategory = modelData.key
                                        settingsScroll.contentItem.contentY = 0
                                    }
                                }
                            }

                            // Sub-items with the thin vertical guide line.
                            Item {
                                visible: Ui.settingsCategory === modelData.key && modelData.subs.length > 0 && Ui.settingsSearch.length === 0
                                width: parent.width
                                height: visible ? subCol.height + 4 : 0

                                Rectangle {
                                    x: 11
                                    y: 4
                                    width: 1.5
                                    height: parent.height - 12
                                    color: Theme.divider
                                }
                                Column {
                                    id: subCol
                                    x: 24
                                    y: 2
                                    spacing: 0
                                    Repeater {
                                        model: modelData.subs
                                        Rectangle {
                                            width: subCol.width - 14
                                            height: 25
                                            radius: 6
                                            color: subMouse.containsMouse ? Theme.rowHover : "transparent"
                                            Text {
                                                anchors.left: parent.left
                                                anchors.leftMargin: 4
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: modelData.label
                                                color: Theme.text2
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                            }
                                            MouseArea {
                                                id: subMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: root.scrollToSection(modelData.target)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item { width: 1; height: 6 }
                }
            }
        }

        // ---- Right pane --------------------------------------------------
        ScrollView {
            id: settingsScroll
            anchors.left: sidebar.right
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            Item {
                width: settingsScroll.availableWidth
                height: contentCol.implicitHeight + 40

                Column {
                    id: contentCol
                    x: 26
                    y: 20
                    width: parent.width - 52
                    spacing: 18

                    // Search results.
                    Column {
                        visible: Ui.settingsSearch.trim().length > 0
                        width: parent.width
                        spacing: 10

                        Text {
                            text: "Search"
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: 24
                            font.weight: Font.Bold
                        }
                        Text {
                            text: root.searchResults.length === 0 ? "No settings match “" + Ui.settingsSearch + "”." : root.searchResults.length + " settings match “" + Ui.settingsSearch + "”"
                            color: Theme.text2
                            font.family: Theme.fontFamily
                            font.pixelSize: 13
                        }
                        GlassCard {
                            visible: root.searchResults.length > 0
                            width: parent.width
                            Column {
                                x: 14
                                width: parent.width - 28
                                Repeater {
                                    model: root.searchResults
                                    Item {
                                        width: parent.width
                                        height: 44
                                        RowLayout {
                                            anchors.fill: parent
                                            spacing: 10
                                            Icon { name: modelData.icon; size: 16; color: Theme.text2; Layout.preferredWidth: 18 }
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 1
                                                Text { Layout.fillWidth: true; text: modelData.title; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; elide: Text.ElideRight }
                                                Text { text: root.categoryLabel(modelData.cat); color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                            }
                                            Icon { name: "chevron-right"; size: 14; color: Theme.text3 }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Ui.settingsCategory = modelData.cat
                                                Ui.settingsSearch = ""
                                                settingsScroll.contentItem.contentY = 0
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ================= General =============================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "general"
                        width: parent.width
                        spacing: 12
                        Text { text: "General"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }

                        Text { text: "Playback"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 14
                                width: parent.width - 28
                                spacing: 0
                                Item {
                                    width: parent.width
                                    height: 52
                                    SettingRow {
                                        anchors.fill: parent
                                        title: "Resume playback"
                                        subtitle: "Pick up where you left off next time you open a video."
                                        Toggle { checked: Prefs.settings["resumePlayback"] !== false; onToggled: v => Prefs.setValue("resumePlayback", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 52
                                    SettingRow {
                                        anchors.fill: parent
                                        title: "Keep playback history"
                                        subtitle: "Remember videos in History, privately on this PC."
                                        Toggle { checked: Prefs.settings["keepHistory"] !== false; onToggled: v => Prefs.setValue("keepHistory", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 52
                                    SettingRow {
                                        anchors.fill: parent
                                        title: "Pause when minimised"
                                        subtitle: "Pause the picture while the window is minimised."
                                        Toggle { checked: Prefs.settings["pauseOnMinimize"] === true; onToggled: v => Prefs.setValue("pauseOnMinimize", v) }
                                    }
                                }
                            }
                        }

                        Text { text: "Library"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 14
                                width: parent.width - 28
                                Item {
                                    width: parent.width
                                    height: 38
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "folder"
                                        title: "Videos folder"
                                        SettingText { text: Library.videosFolder }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 36
                                    Row {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 7
                                        Icon { name: "movie"; size: 15; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "Formats: MP4, MKV, WebM, MOV, AVI, MPEG-TS, OGV, 3GP, FLV, WMV and more — decoded by libmpv/FFmpeg."
                                            color: Theme.text2
                                            font.family: Theme.fontFamily
                                            font.pixelSize: 12
                                            elide: Text.ElideRight
                                            width: Math.min(implicitWidth, parent.parent.width - 30)
                                        }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 40
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 8
                                        Icon { name: "folder-open"; size: 15; color: Theme.text2; Layout.preferredWidth: 16 }
                                        Text { Layout.fillWidth: true; text: "Open the configuration folder"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 13 }
                                        Text { text: "Open"; color: Theme.accent; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Ui.openConfigFolderRequested()
                                    }
                                }
                            }
                        }

                        Text { text: "About"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 14
                                width: parent.width - 28
                                spacing: 6
                                Row {
                                    spacing: 10
                                    Rectangle {
                                        width: 34
                                        height: 34
                                        radius: 8
                                        gradient: Gradient { GradientStop { position: 0; color: "#3aa0ff" } GradientStop { position: 1; color: "#0a5cff" } }
                                        Icon { anchors.centerIn: parent; name: "play"; size: 17; color: "#ffffff" }
                                    }
                                    Column {
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 1
                                        Text { text: "Nyshale Videos 0.2.0"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.DemiBold }
                                        Text { text: "An IINA-inspired video player on the Wild OS Videos libmpv engine"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                    }
                                }
                                Text {
                                    width: parent.width
                                    text: "Free software under the GNU GPL v3 or later. No accounts, no paid services, no telemetry. Interface and feature set modelled on IINA 1.5 (GPLv3); engine from Wild OS Videos (GPLv3)."
                                    color: Theme.text2
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                    lineHeight: 1.25
                                }
                                Item { width: 1; height: 4 }
                            }
                        }
                    }

                    // ================= Interface ==========================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "interface"
                        width: parent.width
                        spacing: 12
                        Text { text: "Interface"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }

                        Text { text: "Appearance"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 14
                                width: parent.width - 28
                                Item {
                                    width: parent.width
                                    height: 44
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "contrast"
                                        title: "Theme"
                                        SegmentedControl {
                                            width: 190
                                            options: ["Dark", "Light", "Auto"]
                                            currentIndex: Prefs.settings["theme"] === "light" ? 1 : (Prefs.settings["theme"] === "auto" ? 2 : 0)
                                            onActivated: index => Prefs.setValue("theme", ["dark", "light", "auto"][index])
                                        }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 46
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "glass-layers"
                                        title: "Liquid Glass"
                                        subtitle: "Translucent glass for the OSD, controller and sidebars."
                                        Toggle { checked: Prefs.settings["liquidSidebar"] !== false; onToggled: v => Prefs.setValue("liquidSidebar", v) }
                                    }
                                }
                                Item {
                                    width: parent.width
                                    height: 38
                                    SettingRow {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 24
                                        anchors.verticalCenter: parent.verticalCenter
                                        title: "On Screen Display"
                                        Toggle { checked: Prefs.settings["liquidOsd"] !== false; onToggled: v => Prefs.setValue("liquidOsd", v) }
                                    }
                                }
                                Item {
                                    width: parent.width
                                    height: 38
                                    SettingRow {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.leftMargin: 24
                                        anchors.verticalCenter: parent.verticalCenter
                                        title: "On Screen Controller"
                                        Toggle { checked: Prefs.settings["liquidOsc"] !== false; onToggled: v => Prefs.setValue("liquidOsc", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 48
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "layout-lines"
                                        title: "Compact Interface"
                                        subtitle: "A smaller controller with tighter spacing."
                                        Toggle { checked: Prefs.settings["compactInterface"] === true; onToggled: v => Prefs.setValue("compactInterface", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 48
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "fit"
                                        title: "Edge-to-Edge Video"
                                        subtitle: "Picture reaches the window edges; sidebars float over it."
                                        Toggle { checked: Prefs.settings["edgeToEdge"] !== false; onToggled: v => Prefs.setValue("edgeToEdge", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 48
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "lock"
                                        title: "Lock Window Aspect Ratio"
                                        subtitle: "Keep the window at the video's shape while resizing."
                                        Toggle { checked: Prefs.settings["lockAspectRatio"] === true; onToggled: v => Prefs.setValue("lockAspectRatio", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 38
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "monitor"
                                        title: "Show On Screen Display while changing settings"
                                        Toggle { checked: Prefs.settings["showOsd"] !== false; onToggled: v => Prefs.setValue("showOsd", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 48
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "sidebar"
                                        title: "Settings sidebar width"
                                        IinaSlider {
                                            width: 150
                                            from: 280
                                            to: 480
                                            stepSize: 4
                                            value: Prefs.settings["sidebarWidth"] || 352
                                            onMoved: v => Prefs.setValue("sidebarWidth", Math.round(v))
                                        }
                                        SettingText { text: Math.round(Prefs.settings["sidebarWidth"] || 352) + " px" }
                                    }
                                }
                            }
                        }

                        Text { text: "On Screen Controller"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        Row {
                            width: parent.width
                            spacing: 10
                            Repeater {
                                model: [
                                    { key: "floating", label: "Floating", icon: "osc-floating" },
                                    { key: "top", label: "Top", icon: "osc-top" },
                                    { key: "bottom", label: "Bottom", icon: "osc-bottom" }
                                ]
                                OptionCard {
                                    width: (parent.width - 20) / 3
                                    height: 58
                                    icon: modelData.icon
                                    title: modelData.label
                                    selected: (Prefs.settings["oscPosition"] || "floating") === modelData.key
                                    onClicked: Prefs.setValue("oscPosition", modelData.key)
                                }
                            }
                        }

                        GlassCard {
                            width: parent.width
                            Column {
                                x: 14
                                width: parent.width - 28
                                Item {
                                    width: parent.width
                                    height: 44
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "mouse"
                                        title: "Single click on the picture"
                                        SegmentedControl {
                                            width: 318
                                            fontSize: 11
                                            options: ["Play / Pause", "Toggle Controls", "Do Nothing"]
                                            currentIndex: ["playPause", "toggleControls", "none"].indexOf(Prefs.settings["singleClick"] || "playPause")
                                            onActivated: index => Prefs.setValue("singleClick", ["playPause", "toggleControls", "none"][index])
                                        }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 44
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "mouse"
                                        title: "Double click on the picture"
                                        SegmentedControl {
                                            width: 260
                                            fontSize: 12
                                            options: ["Full Screen", "Play / Pause", "Do Nothing"]
                                            currentIndex: ["fullscreen", "playPause", "none"].indexOf(Prefs.settings["doubleClick"] || "fullscreen")
                                            onActivated: index => Prefs.setValue("doubleClick", ["fullscreen", "playPause", "none"][index])
                                        }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 44
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "mouse"
                                        title: "Scroll wheel over the picture"
                                        SegmentedControl {
                                            width: 240
                                            fontSize: 11
                                            options: ["Volume", "Seek", "Do Nothing"]
                                            currentIndex: ["volume", "seek", "none"].indexOf(Prefs.settings["scrollAction"] || "volume")
                                            onActivated: index => Prefs.setValue("scrollAction", ["volume", "seek", "none"][index])
                                        }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 46
                                    SettingRow {
                                        anchors.fill: parent
                                        title: "Volume step"
                                        SliderWithValue {
                                            from: 1
                                            to: 20
                                            step: 1
                                            value: Prefs.settings["volumeStep"] || 5
                                            onChange: v => Prefs.setValue("volumeStep", Math.round(v))
                                        }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 46
                                    SettingRow {
                                        anchors.fill: parent
                                        title: "Wheel seek step"
                                        SliderWithValue {
                                            from: 1
                                            to: 30
                                            step: 1
                                            value: Prefs.settings["wheelSeekStep"] || 5
                                            suffix: " s"
                                            onChange: v => Prefs.setValue("wheelSeekStep", Math.round(v))
                                        }
                                    }
                                }
                            }
                        }

                        Text { text: "Sidebar Position"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 14
                                width: parent.width - 28
                                Item {
                                    width: parent.width
                                    height: 40
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "gear"
                                        title: "Settings"
                                        SidePicker { value: Prefs.settings["settingsSide"] || "right"; onPicked: side => Prefs.setValue("settingsSide", side) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 40
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "playlist"
                                        title: "Playlist and Chapters"
                                        SidePicker { value: Prefs.settings["playlistSide"] || "left"; onPicked: side => Prefs.setValue("playlistSide", side) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 40
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "plugin"
                                        title: "Plugins"
                                        SidePicker { value: Prefs.settings["pluginsSide"] || "left"; onPicked: side => Prefs.setValue("pluginsSide", side) }
                                    }
                                }
                            }
                        }
                    }

                    // ================= Video ==============================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "video"
                        width: parent.width
                        spacing: 12
                        Text { text: "Video"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }

                        Text { text: "Decoding"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 0

                                Item {
                                    width: parent.width
                                    height: 58

                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 10
                                        Icon { name: "chip"; size: 16; color: Theme.text2; Layout.preferredWidth: 18 }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text { text: "Number of threads"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium }
                                            Text { text: "Default: 0 (Auto)"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                        }
                                        Stepper {
                                            from: 0
                                            to: 32
                                            value: Prefs.settings["videoThreads"] || 0
                                            onChanged: v => Prefs.setValue("videoThreads", v)
                                        }
                                    }
                                }
                                Divider {}

                                Item {
                                    width: parent.width
                                    height: 38

                                    Row {
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 10
                                        Icon { name: "chip"; size: 16; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Hardware decoder"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium }
                                    }
                                }

                                Column {
                                    width: parent.width
                                    spacing: 8

                                    Repeater {
                                        model: [
                                            { key: "disabled", title: "Disabled", subtitle: "Disable hardware decoding." },
                                            { key: "auto", title: "Auto", subtitle: "Enable hardware decoding. However, most of the video filters won't work properly." },
                                            { key: "copy", title: "Auto (Copy)", subtitle: "Enable hardware decoding. It will consume double the memory but work with video filters." }
                                        ]
                                        OptionCard {
                                            width: parent.width
                                            title: modelData.title
                                            subtitle: modelData.subtitle
                                            selected: (Prefs.settings["hardwareDecoding"] || "auto") === modelData.key
                                            onClicked: Prefs.setValue("hardwareDecoding", modelData.key)
                                        }
                                    }
                                }
                                Item { width: 1; height: 8 }
                            }
                        }

                        Text { text: "Live Text"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                Item {
                                    width: parent.width
                                    height: 64
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "text"
                                        title: "Live Text"
                                        subtitle: "Show a Live Text overlay on paused frames. Not available in this Linux build (macOS 13+ feature)."
                                        Toggle { checked: false; enabled: false }
                                    }
                                }
                            }
                        }

                        Text { text: "Color and HDR"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                Item {
                                    width: parent.width
                                    height: 50
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "palette"
                                        title: "Load ICC profile"
                                        subtitle: "Use the display colour profile for colour-managed output."
                                        Toggle { checked: Prefs.settings["iccProfile"] !== false; onToggled: v => Prefs.setValue("iccProfile", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 50
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "filter"
                                        title: "Deinterlace"
                                        subtitle: "Deinterlace interlaced video (DVD, broadcast TV)."
                                        Toggle { checked: Prefs.settings["deinterlace"] === true; onToggled: v => Prefs.setValue("deinterlace", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 50
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "camera"
                                        title: "Screenshot format"
                                        SegmentedControl {
                                            width: 130
                                            fontSize: 12
                                            options: ["PNG", "JPEG"]
                                            currentIndex: (Prefs.settings["screenshotFormat"] || "png") === "jpeg" ? 1 : 0
                                            onActivated: index => Prefs.setValue("screenshotFormat", index === 0 ? "png" : "jpeg")
                                        }
                                    }
                                }
                            }
                        }

                        Text { text: "Picture"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 8
                                PictureAdjust { icon: "sun"; label: "Brightness"; prefKey: "brightness" }
                                PictureAdjust { icon: "contrast"; label: "Contrast"; prefKey: "contrast" }
                                PictureAdjust { icon: "palette"; label: "Saturation"; prefKey: "saturation" }
                                PictureAdjust { icon: "brightness"; label: "Gamma"; prefKey: "gamma" }
                                PictureAdjust { icon: "palette"; label: "Hue"; prefKey: "hue" }
                                Item {
                                    width: parent.width
                                    height: 30
                                    Row {
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        spacing: 6
                                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Reset all adjustments"; color: Theme.accent; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            for (const k of ["brightness", "contrast", "saturation", "gamma", "hue"])
                                                Prefs.setValue(k, 0)
                                            Ui.osd("Picture adjustments reset", "refresh", -1)
                                        }
                                    }
                                }
                                Item { width: 1; height: 2 }
                            }
                        }
                    }

                    // ================= Audio ==============================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "audio"
                        width: parent.width
                        spacing: 12
                        Text { text: "Audio"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }

                        Text { text: "Equalizer"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 10

                                SettingRow {
                                    width: parent.width
                                    icon: "eq"
                                    title: "Preset"
                                    Flow {
                                        width: 320
                                        spacing: 5
                                        Repeater {
                                            model: ["Flat", "Rock", "Pop", "Jazz", "Classical", "Bass Boost", "Vocal", "Custom"]
                                            Rectangle {
                                                readonly property bool selected: (Prefs.settings["eqPreset"] || "Flat") === modelData
                                                width: lab.implicitWidth + 16
                                                height: 24
                                                radius: 12
                                                color: selected ? Theme.accent : (chipM.containsMouse ? Theme.rowHover : Theme.chipBg)
                                                Text { id: lab; anchors.centerIn: parent; text: modelData; color: selected ? "#ffffff" : Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: selected ? Font.DemiBold : Font.Normal }
                                                MouseArea {
                                                    id: chipM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: root.applyEqPreset(modelData)
                                                }
                                            }
                                        }
                                    }
                                }

                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    spacing: Math.max(4, (parent.width - 10 * 40) / 9)
                                    Repeater {
                                        model: 10
                                        EqBand {
                                            implicitWidth: 40
                                            width: 40
                                            label: ["31", "62", "125", "250", "500", "1K", "2K", "4K", "8K", "16K"][index]
                                            value: {
                                                const g = Prefs.settings["eqGains"] || []
                                                return Number(g[index] || 0)
                                            }
                                            onMoved: v => root.setEqBand(index, v)
                                        }
                                    }
                                }
                                Text {
                                    width: parent.width
                                    horizontalAlignment: Text.AlignHCenter
                                    text: "Double-click a band to return it to 0 dB. Changes apply immediately while the video plays."
                                    color: Theme.text3
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                }
                                Item { width: 1; height: 2 }
                            }
                        }

                        Text { text: "Sound"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 0
                                Item {
                                    width: parent.width
                                    height: 34
                                    SettingRow { anchors.fill: parent; icon: "clock"; title: "Audio delay"; SettingText { text: (Player.audioDelay > 0 ? "+" : "") + Player.audioDelay.toFixed(2) + " s" } }
                                }
                                IinaSlider {
                                    width: parent.width
                                    from: -10
                                    to: 10
                                    stepSize: 0.05
                                    value: Player.audioDelay
                                    resetOnDoubleClick: true
                                    resetTo: 0
                                    onMoved: v => Player.audioDelay = Math.round(v * 100) / 100
                                    onEditingFinished: Ui.osd("Audio delay " + (Player.audioDelay > 0 ? "+" : "") + Player.audioDelay.toFixed(2) + "s", "clock", -1)
                                }
                                Item { width: 1; height: 8 }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 40
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "audio"
                                        title: "Output device"
                                        SettingText { text: "System default (PipeWire / PulseAudio)" }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 40
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "volume"
                                        title: "Volume"
                                        SettingText { text: (Player.muted ? "Muted" : Player.volume + "%") }
                                    }
                                }
                            }
                        }
                    }

                    // ================= Subtitles ==========================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "subtitles"
                        width: parent.width
                        spacing: 12
                        Text { text: "Subtitles"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }

                        Text { text: "Auto Load"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                Item {
                                    width: parent.width
                                    height: 50
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "subtitles"
                                        title: "Load subtitles beside the video"
                                        subtitle: "Pick up Movie.en.srt, Movie.ass and files in a Subtitles folder automatically."
                                        Toggle { checked: Prefs.settings["autoLoadSubtitles"] !== false; onToggled: v => Prefs.setValue("autoLoadSubtitles", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 46
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "globe"
                                        title: "Preferred language"
                                        Field {
                                            width: 86
                                            text: Prefs.settings["subLanguage"] || "eng"
                                            onCommitted: t => Prefs.setValue("subLanguage", t.trim().toLowerCase())
                                        }
                                    }
                                }
                            }
                        }

                        Text { text: "Text Subtitles"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 0

                                Item {
                                    width: parent.width
                                    height: 48
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 10
                                        Text { text: "Aa"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold; Layout.preferredWidth: 18 }
                                        Text { text: "Font"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium; Layout.fillWidth: true }
                                        Field {
                                            width: 120
                                            text: Prefs.settings["subFont"] || "Inter"
                                            onCommitted: t => Prefs.setValue("subFont", t.trim().length > 0 ? t.trim() : "Inter")
                                        }
                                        Field {
                                            width: 58
                                            text: "" + (Prefs.settings["subFontSize"] || 55)
                                            onCommitted: t => {
                                                const v = parseInt(t)
                                                if (!isNaN(v))
                                                    Prefs.setValue("subFontSize", Math.max(20, Math.min(120, v)))
                                            }
                                        }
                                    }
                                }
                                Divider {}

                                Item {
                                    width: parent.width
                                    height: 48
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 10
                                        Icon { name: "palette"; size: 16; color: Theme.text2; Layout.preferredWidth: 18 }
                                        Text { text: "Colour"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium; Layout.fillWidth: true }
                                        Row {
                                            spacing: 6
                                            Repeater {
                                                model: ["#ffffff", "#ffe066", "#7ee787", "#7dd3fc", "#ff9db1", "#ffb454"]
                                                Rectangle {
                                                    width: 22
                                                    height: 22
                                                    radius: 11
                                                    color: modelData
                                                    border.width: (Prefs.settings["subColor"] || "#ffffff").toLowerCase() === modelData ? 2 : 1
                                                    border.color: (Prefs.settings["subColor"] || "#ffffff").toLowerCase() === modelData ? Theme.accent : Qt.rgba(1, 1, 1, 0.22)
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        anchors.margins: -1
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: Prefs.setValue("subColor", modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                                Divider {}

                                Item {
                                    width: parent.width
                                    height: 50
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 10
                                        Icon { name: "text"; size: 16; color: Theme.text2; Layout.preferredWidth: 18 }
                                        Text { text: "Border Style"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium; Layout.preferredWidth: 110 }
                                        SegmentedControl {
                                            Layout.fillWidth: true
                                            segmentHeight: 28
                                            fontSize: 12.5
                                            options: ["None", "Outline and Shadow", "Opaque Box"]
                                            currentIndex: Number(Prefs.settings["subBorderStyle"] ?? 1)
                                            onActivated: index => Prefs.setValue("subBorderStyle", index)
                                        }
                                    }
                                }
                                Divider {}

                                Item {
                                    width: parent.width
                                    height: 50
                                    visible: Number(Prefs.settings["subBorderStyle"] ?? 1) === 1
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 10
                                        Icon { name: "dot"; size: 16; color: Theme.text2; Layout.preferredWidth: 18 }
                                        Text { text: "Border"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium; Layout.fillWidth: true }
                                        Text { text: "Size"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                        Field {
                                            width: 54
                                            text: "" + Number(Prefs.settings["subBorderSize"] ?? 3)
                                            onCommitted: t => {
                                                const v = parseFloat(t)
                                                if (!isNaN(v))
                                                    Prefs.setValue("subBorderSize", Math.max(0, Math.min(8, v)))
                                            }
                                        }
                                        Text { text: "Colour"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                        Row {
                                            spacing: 5
                                            Repeater {
                                                model: ["#000000", "#ffffff", "#5b2c6f"]
                                                Rectangle {
                                                    width: 22
                                                    height: 22
                                                    radius: 11
                                                    color: modelData
                                                    border.width: (Prefs.settings["subBorderColor"] || "#000000").toLowerCase() === modelData ? 2 : 1
                                                    border.color: (Prefs.settings["subBorderColor"] || "#000000").toLowerCase() === modelData ? Theme.accent : Qt.rgba(1, 1, 1, 0.22)
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: Prefs.setValue("subBorderColor", modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                                Divider {}

                                Item {
                                    width: parent.width
                                    height: 50
                                    visible: Number(Prefs.settings["subBorderStyle"] ?? 1) === 1
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 10
                                        Icon { name: "text"; size: 16; color: Theme.text2; Layout.preferredWidth: 18 }
                                        Text { text: "Shadow"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium; Layout.fillWidth: true }
                                        Text { text: "Offset"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                        Stepper {
                                            from: 0
                                            to: 10
                                            value: Prefs.settings["subShadowOffset"] || 0
                                            onChanged: v => Prefs.setValue("subShadowOffset", v)
                                        }
                                    }
                                }
                                Divider {}

                                Item {
                                    width: parent.width
                                    height: 42
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 10
                                        Text { text: "Abc"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 13; font.weight: Font.DemiBold; Layout.preferredWidth: 18 }
                                        Text { text: "Other Styles"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium; Layout.fillWidth: true }
                                        Icon { name: "chevron-right"; size: 14; color: Theme.text3 }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Player.setOption("sub-bold", "yes")
                                            Ui.osd("Bold subtitles toggled", "text", -1)
                                        }
                                    }
                                }
                            }
                        }

                        Text { text: "Position"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 0
                                Item {
                                    width: parent.width
                                    height: 46
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 10
                                        Icon { name: "jump"; size: 16; color: Theme.text2; Layout.preferredWidth: 18 }
                                        Text { text: "Align"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium; Layout.fillWidth: true }
                                        Text { text: "X"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                        SegmentedControl {
                                            width: 170
                                            segmentHeight: 26
                                            fontSize: 12
                                            options: ["Left", "Center", "Right"]
                                            currentIndex: Math.max(0, ["left", "center", "right"].indexOf(Prefs.settings["subAlignX"] || "center"))
                                            onActivated: index => Prefs.setValue("subAlignX", ["left", "center", "right"][index])
                                        }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 46
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 10
                                        Icon { name: "fit"; size: 16; color: Theme.text2; Layout.preferredWidth: 18 }
                                        Text { text: "Margin"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium; Layout.fillWidth: true }
                                        Text { text: "X"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                        Field {
                                            width: 62
                                            text: "" + (Prefs.settings["subMarginX"] ?? 25)
                                            onCommitted: t => {
                                                const v = parseInt(t)
                                                if (!isNaN(v))
                                                    Prefs.setValue("subMarginX", Math.max(0, Math.min(100, v)))
                                            }
                                        }
                                        Text { text: "Y"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                        Field {
                                            width: 62
                                            text: "" + (Prefs.settings["subMarginY"] ?? 22)
                                            onCommitted: t => {
                                                const v = parseInt(t)
                                                if (!isNaN(v))
                                                    Prefs.setValue("subMarginY", Math.max(0, Math.min(100, v)))
                                            }
                                        }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 54
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 10
                                        Icon { name: "jump"; size: 16; color: Theme.text2; Layout.preferredWidth: 18 }
                                        Text { text: "Vertical position"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium; Layout.fillWidth: true }
                                        IinaSlider {
                                            Layout.preferredWidth: 180
                                            from: 0
                                            to: 100
                                            stepSize: 1
                                            value: Prefs.settings["subVerticalPosition"] ?? 100
                                            onMoved: v => Prefs.setValue("subVerticalPosition", Math.round(v))
                                        }
                                        Stepper {
                                            from: 0
                                            to: 100
                                            value: Prefs.settings["subVerticalPosition"] ?? 100
                                            onChanged: v => Prefs.setValue("subVerticalPosition", v)
                                        }
                                        Text { text: "%"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                    }
                                }
                            }
                        }

                        Text { text: "Online Subtitles"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                Item {
                                    width: parent.width
                                    height: 44
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "globe"
                                        title: "Online subtitle search"
                                        subtitle: "OpenSubtitles REST search — free, no account."
                                        Toggle { checked: Prefs.settings["pluginOnlineSubtitles"] !== false; onToggled: v => Prefs.setValue("pluginOnlineSubtitles", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 42
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 8
                                        Icon { name: "search"; size: 15; color: Theme.text2; Layout.preferredWidth: 18 }
                                        Text { Layout.fillWidth: true; text: "Search for subtitles for the current video…"; color: Theme.accent; font.family: Theme.fontFamily; font.pixelSize: 13; font.weight: Font.DemiBold }
                                        Icon { name: "chevron-right"; size: 14; color: Theme.text3 }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Ui.closeSettings()
                                            Ui.openSubtitleSearch()
                                        }
                                    }
                                }
                            }
                        }

                        Text { text: "Other"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 6
                                Text {
                                    width: parent.width
                                    text: "ASS/SSA subtitles keep their authored styles; the text style settings above apply to plain-text (SRT, WebVTT) subtitles and bitmap subtitles are drawn as images by libmpv. Downloaded subtitles are saved to ~/.cache/nyshale-videos/subtitles and loaded straight away."
                                    color: Theme.text2
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                    lineHeight: 1.25
                                }
                                Text {
                                    text: "Open subtitles folder…"
                                    color: Theme.accent
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: Ui.openSubtitlesFolderRequested() }
                                }
                                Item { width: 1; height: 2 }
                            }
                        }
                    }

                    // ================= Network ============================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "network"
                        width: parent.width
                        spacing: 12
                        Text { text: "Network"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }

                        Text { text: "Online Subtitles"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                Item {
                                    width: parent.width
                                    height: 42
                                    SettingRow { anchors.fill: parent; icon: "globe"; title: "Provider"; SettingText { text: "OpenSubtitles (REST API)" } }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 48
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "download"
                                        title: "Allow online subtitle search"
                                        subtitle: "Sends only the video's name or your query to OpenSubtitles."
                                        Toggle { checked: Prefs.settings["pluginOnlineSubtitles"] !== false; onToggled: v => Prefs.setValue("pluginOnlineSubtitles", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 42
                                    SettingRow { anchors.fill: parent; icon: "globe"; title: "Preferred language"; SettingText { text: Prefs.settings["subLanguage"] || "eng" } }
                                }
                            }
                        }

                        Text { text: "Streaming"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 6
                                Text {
                                    width: parent.width
                                    text: "Direct links (http, https, HLS/m3u8, rtsp, rtmp, ftp, mms) play through FFmpeg via Open URL… or when Nyshale Videos is the default handler for web video links. yt-dlp style site extraction is off."
                                    color: Theme.text2
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                    lineHeight: 1.25
                                }
                                Item { width: 1; height: 2 }
                            }
                        }

                        Text { text: "Privacy"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 6
                                Row {
                                    spacing: 8
                                    Icon { name: "lock"; size: 15; color: Theme.success; anchors.verticalCenter: parent.verticalCenter }
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: "No accounts, no telemetry, no analytics"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 13; font.weight: Font.Medium }
                                }
                                Text {
                                    width: parent.width
                                    text: "Playback positions, history, thumbnails and settings never leave this PC. The only network requests are ones you start: opening a link, or searching for and downloading a subtitle."
                                    color: Theme.text2
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                    lineHeight: 1.25
                                }
                                Item { width: 1; height: 2 }
                            }
                        }
                    }

                    // ================= Control ============================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "control"
                        width: parent.width
                        spacing: 12
                        Text { text: "Control"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }

                        Text { text: "Mouse and Touchpad"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                Item {
                                    width: parent.width
                                    height: 44
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "mouse"
                                        title: "Single click on the picture"
                                        SegmentedControl { width: 320; fontSize: 11; options: ["Play / Pause", "Toggle Controls", "Do Nothing"]; currentIndex: ["playPause", "toggleControls", "none"].indexOf(Prefs.settings["singleClick"] || "playPause"); onActivated: index => Prefs.setValue("singleClick", ["playPause", "toggleControls", "none"][index]) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 44
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "mouse"
                                        title: "Double click on the picture"
                                        SegmentedControl { width: 280; fontSize: 12; options: ["Full Screen", "Play / Pause", "Do Nothing"]; currentIndex: ["fullscreen", "playPause", "none"].indexOf(Prefs.settings["doubleClick"] || "fullscreen"); onActivated: index => Prefs.setValue("doubleClick", ["fullscreen", "playPause", "none"][index]) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 44
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "mouse"
                                        title: "Scroll wheel over the picture"
                                        SegmentedControl { width: 230; fontSize: 12; options: ["Volume", "Seek", "Do Nothing"]; currentIndex: ["volume", "seek", "none"].indexOf(Prefs.settings["scrollAction"] || "volume"); onActivated: index => Prefs.setValue("scrollAction", ["volume", "seek", "none"][index]) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 48
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "speed"
                                        title: "Seek step"
                                        subtitle: "Used by the arrow keys and the wheel when set to seek."
                                        SliderWithValue { from: 1; to: 60; step: 1; value: Prefs.settings["seekStep"] || 5; suffix: " s"; onChange: v => Prefs.setValue("seekStep", Math.round(v)) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 48
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "volume"
                                        title: "Volume step"
                                        SliderWithValue { from: 1; to: 20; step: 1; value: Prefs.settings["volumeStep"] || 5; suffix: " %"; onChange: v => Prefs.setValue("volumeStep", Math.round(v)) }
                                    }
                                }
                            }
                        }

                        Text { text: "Gestures"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 7
                                GestureRow { keys: "Click"; action: "Play or pause the video"; }
                                GestureRow { keys: "Double-click"; action: "Toggle full screen"; }
                                GestureRow { keys: "Right-click"; action: "Open the context menu (playback, speed, audio, subtitles, picture)"; }
                                GestureRow { keys: "Wheel"; action: "Volume (or seek, as set above)"; }
                                GestureRow { keys: "Drag in Picture in Picture"; action: "Move the floating window"; }
                                GestureRow { keys: "Drop files"; action: "Open videos, folders or subtitle files dropped on the window"; }
                                Item { width: 1; height: 2 }
                            }
                        }
                    }

                    // ================= Key Bindings =======================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "key"
                        width: parent.width
                        spacing: 12
                        Text { text: "Key Bindings"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }
                        Text {
                            text: "Shortcuts follow IINA's defaults, adapted to Linux desktop modifiers (Ctrl in place of Command). “Watching” shortcuts are active while a video is open."
                            color: Theme.text2
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                            width: parent.width
                        }

                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                Repeater {
                                    model: [
                                        { keys: ["Space"], action: "Play or pause" },
                                        { keys: ["←", "→"], action: "Seek back / forward by the seek step (5 s)" },
                                        { keys: ["⌥←", "⌥→"], action: "Step one frame back / forward" },
                                        { keys: ["⇧←", "⇧→"], action: "Seek to the previous / next subtitle" },
                                        { keys: ["↑", "↓"], action: "Volume up / down by the volume step (5%)" },
                                        { keys: ["⌥↑", "⌥↓"], action: "Volume up / down by 1%" },
                                        { keys: ["M"], action: "Mute / unmute" },
                                        { keys: ["F", "F11", "Ctrl+F"], action: "Toggle full screen" },
                                        { keys: ["C"], action: "Cycle subtitle tracks (including Off)" },
                                        { keys: ["A"], action: "Cycle audio tracks" },
                                        { keys: ["N", "P"], action: "Next / previous video in the playlist" },
                                        { keys: ["[", "]"], action: "Slower / faster (0.25× steps)" },
                                        { keys: ["\\"], action: "Normal speed (1×)" },
                                        { keys: ["L"], action: "Toggle loop of the current file" },
                                        { keys: ["⇧L"], action: "Toggle loop of the playlist" },
                                        { keys: ["Ctrl+S"], action: "Save a screenshot to Pictures/Screenshots" },
                                        { keys: ["S"], action: "Show / hide the settings sidebar" },
                                        { keys: ["B"], action: "Show / hide the playlist and chapters sidebar" },
                                        { keys: ["I"], action: "Show / hide the inspector" },
                                        { keys: ["G"], action: "Search online subtitles (OpenSubtitles)" },
                                        { keys: ["T"], action: "Toggle Music Mode" },
                                        { keys: ["Ctrl+P"], action: "Toggle picture in picture" },
                                        { keys: ["Ctrl+O"], action: "Open a file" },
                                        { keys: ["Ctrl+Shift+O"], action: "Open a URL" },
                                        { keys: ["Ctrl+,"], action: "Open Settings" },
                                        { keys: ["?"], action: "Show the shortcut cheat sheet" },
                                        { keys: ["Esc"], action: "Close a sheet or menu; leave full screen or picture in picture; back to library" }
                                    ]
                                    Item {
                                        width: parent.width
                                        height: 36
                                        Rectangle { visible: index > 0; anchors.top: parent.top; width: parent.width; height: 1; color: Theme.separator }
                                        RowLayout {
                                            anchors.fill: parent
                                            spacing: 6
                                            Row {
                                                Layout.preferredWidth: 190
                                                Layout.alignment: Qt.AlignVCenter
                                                spacing: 5
                                                Repeater {
                                                    model: modelData.keys
                                                    Rectangle {
                                                        height: 22
                                                        width: Math.max(24, keyLabel.implicitWidth + 12)
                                                        radius: 6
                                                        color: Theme.chipBg
                                                        border.width: 1
                                                        border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.10)
                                                        Text { id: keyLabel; anchors.centerIn: parent; text: modelData; color: Theme.text; font.family: Theme.monoFamily; font.pixelSize: 10; font.weight: Font.DemiBold }
                                                    }
                                                }
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: modelData.action
                                                color: Theme.text
                                                font.family: Theme.fontFamily
                                                font.pixelSize: 12
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }
                                }
                                Item { width: 1; height: 6 }
                            }
                        }
                    }

                    // ================= Advanced ===========================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "advanced"
                        width: parent.width
                        spacing: 12
                        Text { text: "Advanced"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }

                        Text { text: "mpv"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                Item {
                                    width: parent.width
                                    height: 62
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "rocket"
                                        title: "Use mpv configuration and scripts"
                                        subtitle: "Read ~/.config/nyshale-videos/mpv.conf and scripts on the next start (config=yes, load-scripts=yes)."
                                        Toggle { checked: Prefs.settings["useMpvConfig"] === true; onToggled: v => Prefs.setValue("useMpvConfig", v) }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 52
                                    SettingRow {
                                        anchors.fill: parent
                                        icon: "chip"
                                        title: "Force override all key bindings"
                                        subtitle: "Skip custom key bindings from input.conf (not used; shortcuts live in the app)."
                                        Toggle { checked: true; enabled: false }
                                    }
                                }
                            }
                        }

                        Text { text: "Extra mpv options"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 8
                                Text {
                                    width: parent.width
                                    text: "Applied to the running player as you type, one option per line as name=value. Example: hwdec=auto-safe or vf=lavfi=[hflip]."
                                    color: Theme.text2
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                }
                                Rectangle {
                                    width: parent.width
                                    height: 104
                                    radius: 8
                                    color: Theme.fieldBg
                                    border.width: 1
                                    border.color: extraInput.activeFocus ? Theme.accent : Theme.fieldBorder
                                    ScrollView {
                                        anchors.fill: parent
                                        anchors.margins: 8
                                        TextArea {
                                            id: extraInput
                                            text: Prefs.settings["extraOptions"] || ""
                                            color: Theme.text
                                            font.family: Theme.monoFamily
                                            font.pixelSize: 12
                                            selectByMouse: true
                                            wrapMode: TextEdit.NoWrap
                                            background: null
                                            padding: 0
                                            onTextChanged: extraDebounce.restart()
                                        }
                                    }
                                }
                                Timer {
                                    id: extraDebounce
                                    interval: 700
                                    onTriggered: {
                                        if ((Prefs.settings["extraOptions"] || "") !== extraInput.text)
                                            Prefs.setValue("extraOptions", extraInput.text)
                                    }
                                }
                                RowLayout {
                                    width: parent.width
                                    spacing: 8
                                    Text { Layout.fillWidth: true; text: "libmpv " + "0.40" + " · Wild OS Videos engine"; color: Theme.text3; font.family: Theme.fontFamily; font.pixelSize: 11 }
                                    Rectangle {
                                        height: 28
                                        width: applyLabel.implicitWidth + 22
                                        radius: 7
                                        color: applyMouse.containsMouse ? Theme.accentHover : Theme.accent
                                        Text { id: applyLabel; anchors.centerIn: parent; text: "Apply Now"; color: "#ffffff"; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                                        MouseArea {
                                            id: applyMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Prefs.setValue("extraOptions", extraInput.text)
                                                Player.applyPreferences()
                                                Ui.osd("mpv options applied", "check-circle", -1)
                                            }
                                        }
                                    }
                                }
                                Item { width: 1; height: 2 }
                            }
                        }

                        Text { text: "Developer"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 6
                                Text {
                                    width: parent.width
                                    text: "Start with NYSHALE_VIDEOS_MPV_LOG=1 in the environment to print libmpv's own log. Headless UI snapshots use NYSHALE_VIDEOS_CAPTURE=<png> together with NYSHALE_VIDEOS_PREVIEW=<scene>."
                                    color: Theme.text2
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                    lineHeight: 1.25
                                }
                                Item { width: 1; height: 2 }
                            }
                        }
                    }

                    // ================= Plugins ============================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "plugins"
                        width: parent.width
                        spacing: 12
                        Text { text: "Plugins"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }

                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                Repeater {
                                    model: [
                                        { icon: "globe", title: "Online Subtitles", subtitle: "Search OpenSubtitles and load the result beside the video", key: "pluginOnlineSubtitles" },
                                        { icon: "subtitles", title: "Local Subtitles", subtitle: "Pick up .srt, .ass and .vtt files named after the video", key: "pluginLocalSubtitles" },
                                        { icon: "history", title: "Playback History", subtitle: "Remember where you stopped and list recent videos", key: "pluginHistory" },
                                        { icon: "music", title: "Music Mode", subtitle: "Play audio and concerts in a focused music layout", key: "pluginMusicMode" },
                                        { icon: "movie", title: "Thumbnails", subtitle: "Draw covers for videos in the welcome library", key: "pluginThumbnails" },
                                        { icon: "camera", title: "Screenshots", subtitle: "Save the current frame to Pictures/Screenshots", key: "pluginScreenshots" },
                                        { icon: "eq", title: "Equalizer", subtitle: "10-band graphic equalizer with presets", key: "pluginEqualizer" }
                                    ]
                                    Item {
                                        width: parent.width
                                        height: 58
                                        Rectangle { visible: index > 0; anchors.top: parent.top; width: parent.width; height: 1; color: Theme.separator }
                                        SettingRow {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            icon: modelData.icon
                                            title: modelData.title
                                            subtitle: modelData.subtitle
                                            Toggle { checked: Prefs.settings[modelData.key] !== false; onToggled: v => Prefs.setValue(modelData.key, v) }
                                        }
                                    }
                                }
                            }
                        }

                        Text { text: "Plugin Folder"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 15; font.weight: Font.DemiBold }
                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                spacing: 6
                                Text {
                                    width: parent.width
                                    text: "IINA plugins are JavaScript bundles built on its plugin API (iina.*). Nyshale Videos keeps its features as switchable built-in plugins and reads mpv scripts from ~/.config/nyshale-videos/scripts when “Use mpv configuration and scripts” is on. Drop .js / .lua mpv scripts or note plugins in the plugin folder to keep them with your settings."
                                    color: Theme.text2
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    wrapMode: Text.Wrap
                                    lineHeight: 1.25
                                }
                                Item {
                                    width: parent.width
                                    height: 32
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 8
                                        Icon { name: "folder-open"; size: 15; color: Theme.text2; Layout.preferredWidth: 16 }
                                        Text { Layout.fillWidth: true; text: "Open Plugin Folder…"; color: Theme.accent; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Ui.openPluginFolderRequested()
                                    }
                                }
                                Item { width: 1; height: 2 }
                            }
                        }
                    }

                    // ================= Utilities ===========================
                    Column {
                        visible: Ui.settingsSearch.length === 0 && Ui.settingsCategory === "utilities"
                        width: parent.width
                        spacing: 12
                        Text { text: "Utilities"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 24; font.weight: Font.Bold }

                        GlassCard {
                            width: parent.width
                            Column {
                                x: 16
                                width: parent.width - 32
                                Item {
                                    width: parent.width
                                    height: 46
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 8
                                        Icon { name: "trash"; size: 15; color: Theme.text2; Layout.preferredWidth: 16 }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text { text: "Clear thumbnail cache"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium }
                                            Text { text: "Covers are made again the next time the library is shown."; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                        }
                                        Text { text: "Clear"; color: Theme.danger; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Ui.clearCacheRequested()
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 46
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 8
                                        Icon { name: "folder-open"; size: 15; color: Theme.text2; Layout.preferredWidth: 16 }
                                        Text { Layout.fillWidth: true; text: "Open downloaded subtitles folder"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium }
                                        Text { text: "Open"; color: Theme.accent; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Ui.openSubtitlesFolderRequested()
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 46
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 8
                                        Icon { name: "folder-open"; size: 15; color: Theme.text2; Layout.preferredWidth: 16 }
                                        Text { Layout.fillWidth: true; text: "Open configuration folder"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium }
                                        Text { text: "Open"; color: Theme.accent; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Ui.openConfigFolderRequested()
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 46
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 8
                                        Icon { name: "refresh"; size: 15; color: Theme.text2; Layout.preferredWidth: 16 }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text { text: "Reset playback history and positions"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium }
                                            Text { text: "Videos start from the beginning again."; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                        }
                                        Text { text: "Reset"; color: Theme.danger; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Positions.clearHistory()
                                            Ui.osd("Playback history cleared", "refresh", -1)
                                        }
                                    }
                                }
                                Divider {}
                                Item {
                                    width: parent.width
                                    height: 46
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 8
                                        Icon { name: "refresh"; size: 15; color: Theme.text2; Layout.preferredWidth: 16 }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text { text: "Reset all settings"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 14; font.weight: Font.Medium }
                                            Text { text: "Back to the defaults: dark theme, floating controller, Auto decoding, Flat equalizer."; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                                        }
                                        Text { text: "Reset"; color: Theme.danger; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            Prefs.reset("")
                                            Ui.osd("Settings reset to defaults", "refresh", -1)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Item { width: 1; height: 12 }
                }
            }
        }
    }

    // ---- Helpers for the equalizer in Settings ---------------------------
    readonly property var eqPresets: ({
        "Flat": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        "Rock": [5, 4, 2, -1, -2, -1, 2, 4, 5, 5],
        "Pop": [-1, 2, 4, 4, 2, -1, -1, 2, 3, 3],
        "Jazz": [3, 2, 1, 2, -2, -2, 0, 2, 3, 4],
        "Classical": [4, 3, 2, 0, -1, -1, 0, 2, 3, 5],
        "Bass Boost": [7, 6, 5, 3, 1, 0, 0, 0, 0, 0],
        "Vocal": [-2, -1, 0, 2, 4, 4, 3, 1, 0, -1]
    })
    function applyEqPreset(name) {
        Prefs.setValue("eqPreset", name)
        if (name === "Custom" || !eqPresets[name])
            return
        const g = eqPresets[name].slice(0)
        Prefs.setValue("eqGains", g)
        Player.setEqualizer(g)
        Ui.osd("Equalizer: " + name, "eq", -1)
    }
    function setEqBand(index, value) {
        const g = []
        const cur = Prefs.settings["eqGains"] || []
        for (let i = 0; i < 10; ++i)
            g.push(Number(cur[i] || 0))
        g[index] = value
        Prefs.setValue("eqPreset", "Custom")
        Prefs.setValue("eqGains", g)
        Player.setEqualizer(g)
    }

    // ---- Inline components ------------------------------------------------
    component Divider: Rectangle {
        width: parent ? parent.width : 0
        height: 1
        color: Theme.separator
    }

    component SettingText: Text {
        color: Theme.text2
        font.family: Theme.fontFamily
        font.pixelSize: 12
        elide: Text.ElideRight
        width: Math.min(implicitWidth, 320)
        horizontalAlignment: Text.AlignRight
    }

    component Field: Rectangle {
        id: fld
        property alias text: ti.text
        signal committed(string text)
        height: 28
        radius: 6
        color: Theme.fieldBg
        border.width: 1
        border.color: ti.activeFocus ? Theme.accent : Theme.fieldBorder

        TextInput {
            id: ti
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 13
            selectByMouse: true
            clip: true
            onEditingFinished: fld.committed(text)
            Keys.onReturnPressed: {
                fld.committed(text)
                focus = false
            }
            Keys.onEnterPressed: {
                fld.committed(text)
                focus = false
            }
            Keys.onEscapePressed: focus = false
        }
    }

    component Stepper: Rectangle {
        id: st
        property int value: 0
        property int from: 0
        property int to: 99
        signal changed(int v)
        width: 106
        height: 30
        radius: 7
        color: Theme.fieldBg
        border.width: 1
        border.color: Theme.fieldBorder

        TextInput {
            id: stInput
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 66
            text: "" + st.value
            color: Theme.text
            font.family: Theme.monoFamily
            font.pixelSize: 12
            validator: IntValidator { bottom: st.from; top: st.to }
            selectByMouse: true
            clip: true
            onEditingFinished: {
                const v = parseInt(text)
                if (!isNaN(v))
                    st.changed(Math.max(st.from, Math.min(st.to, v)))
                text = "" + st.value
            }
            Keys.onUpPressed: st.changed(Math.min(st.to, st.value + 1))
            Keys.onDownPressed: st.changed(Math.max(st.from, st.value - 1))
            Keys.onReturnPressed: {
                const v = parseInt(text)
                if (!isNaN(v))
                    st.changed(Math.max(st.from, Math.min(st.to, v)))
                focus = false
            }
        }
        Column {
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0
            IconButton {
                iconName: "chevron-up"
                iconSize: 11
                buttonSize: 17
                iconColor: Theme.text2
                hoverColor: Theme.rowHover
                onClicked: st.changed(Math.min(st.to, st.value + 1))
            }
            IconButton {
                iconName: "chevron-down"
                iconSize: 11
                buttonSize: 17
                iconColor: Theme.text2
                hoverColor: Theme.rowHover
                onClicked: st.changed(Math.max(st.from, st.value - 1))
            }
        }
    }

    component SliderWithValue: Row {
        id: sv
        property real from: 0
        property real to: 100
        property real step: 1
        property real value: 0
        property string suffix: ""
        signal change(real v)
        spacing: 8
        IinaSlider {
            anchors.verticalCenter: parent.verticalCenter
            width: 170
            from: sv.from
            to: sv.to
            stepSize: sv.step
            value: sv.value
            onMoved: v => sv.change(v)
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round(sv.value) + sv.suffix
            color: Theme.text2
            font.family: Theme.monoFamily
            font.pixelSize: 12
            width: 46
        }
    }

    component OptionCard: Rectangle {
        id: oc
        property string icon: ""
        property string title: "Option"
        property string subtitle: ""
        property bool selected: false
        property bool compact: icon.length > 0
        signal clicked()

        implicitHeight: ocCol.implicitHeight + 22
        height: implicitHeight
        radius: 8
        color: selected ? (Theme.dark ? Qt.rgba(0.0392, 0.5176, 1, 0.18) : Qt.rgba(0.0392, 0.5176, 1, 0.09)) : (ocMouse.containsMouse ? Theme.rowHover : (Theme.dark ? Qt.rgba(1, 1, 1, 0.025) : Qt.rgba(0, 0, 0, 0.018)))
        border.width: selected ? 1.6 : 1
        border.color: selected ? Theme.accent : Theme.cardBorder

        readonly property bool iconMode: icon.length > 0

        Column {
            id: ocCol
            x: 14
            width: parent.width - 28
            y: 11
            spacing: 2

            // Horizontal layout when an icon is set (OSC position cards).
            Row {
                visible: oc.iconMode
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 6
                Icon { name: oc.icon; size: 18; color: oc.selected ? Theme.text : Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                Text { anchors.verticalCenter: parent.verticalCenter; text: oc.title; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: oc.selected ? Font.DemiBold : Font.Medium }
            }

            Text {
                visible: !oc.iconMode
                width: parent.width
                text: oc.title
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 14
                font.weight: oc.selected ? Font.DemiBold : Font.Medium
            }
            Text {
                visible: !oc.iconMode && oc.subtitle.length > 0
                width: parent.width
                text: oc.subtitle
                color: Theme.text2
                font.family: Theme.fontFamily
                font.pixelSize: 12
                wrapMode: Text.Wrap
                lineHeight: 1.2
            }
        }
        MouseArea {
            id: ocMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: oc.clicked()
        }
    }

    component PictureAdjust: Column {
        id: pa
        property string icon: "sun"
        property string label: "Brightness"
        property string prefKey: "brightness"
        readonly property real current: Number(Prefs.settings[pa.prefKey] || 0)
        width: parent ? parent.width : 100
        spacing: 2

        RowLayout {
            width: parent.width
            spacing: 8
            Icon { name: pa.icon; size: 15; color: Theme.text2; Layout.preferredWidth: 16 }
            Text { Layout.fillWidth: true; text: pa.label; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 13; font.weight: Font.Medium }
            Text {
                text: (pa.current > 0 ? "+" : "") + Math.round(pa.current)
                color: pa.current === 0 ? Theme.text3 : Theme.text2
                font.family: Theme.monoFamily
                font.pixelSize: 12
                Layout.preferredWidth: 36
                horizontalAlignment: Text.AlignRight
            }
        }
        IinaSlider {
            width: parent.width
            from: -100
            to: 100
            stepSize: 1
            value: pa.current
            resetOnDoubleClick: true
            resetTo: 0
            onMoved: v => Prefs.setValue(pa.prefKey, Math.round(v))
            onEditingFinished: Ui.osd(pa.label + " " + (pa.current > 0 ? "+" : "") + Math.round(pa.current), pa.icon, (pa.current + 100) / 200)
        }
    }

    component GestureRow: RowLayout {
        property string keys: ""
        property string action: ""
        width: parent ? parent.width : 100
        spacing: 10
        Rectangle {
            Layout.preferredWidth: 170
            height: 24
            radius: 6
            color: Theme.chipBg
            Text { anchors.centerIn: parent; text: keys; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.DemiBold }
        }
        Text { Layout.fillWidth: true; text: action; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
    }
}
