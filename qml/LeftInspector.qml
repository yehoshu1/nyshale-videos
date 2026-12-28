import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// The docked inspector column from IINA's docked UI: a mode pill (Jump,
// Playback Info, Filters, History) and a collapse button, then the pane for
// the chosen mode: exact position and jump fields with quick access frames,
// file/stream details, active filters, or the playback history.
Rectangle {
    id: root

    width: Theme.inspectorWidth
    color: Theme.sidebarBg
    topLeftRadius: 12
    bottomLeftRadius: 12

    readonly property var modes: ["jump", "info", "filters", "history"]
    readonly property string modeTitle: Ui.inspectorMode === "info" ? "Playback Info" : Ui.inspectorMode === "filters" ? "Filters" : Ui.inspectorMode === "history" ? "History" : "Jump"
    readonly property string modeIcon: Ui.inspectorMode === "info" ? "info" : Ui.inspectorMode === "filters" ? "filter" : Ui.inspectorMode === "history" ? "history" : "jump"

    readonly property var historyItems: {
        return Positions.revision >= 0 ? Positions.history() : []
    }
    readonly property var fileDetails: {
        Player.path
        return Player.path.length > 0 ? Library.fileInfo(Player.path) : ({})
    }

    function cycleMode() {
        const i = modes.indexOf(Ui.inspectorMode)
        Ui.inspectorMode = modes[(i + 1) % modes.length]
    }

    function parseTime(text) {
        const clean = ("" + text).trim().replace(",", ".")
        if (clean.indexOf(":") < 0) {
            const secs = parseFloat(clean)
            return isNaN(secs) ? -1 : secs
        }
        const parts = clean.split(":")
        let seconds = 0
        for (let i = 0; i < parts.length; ++i)
            seconds = seconds * 60 + (parseFloat(parts[i]) || 0)
        return seconds
    }

    function applyJumpTime() {
        const t = parseTime(timeField.text)
        if (t >= 0) {
            const target = Player.duration > 0 ? Math.min(t, Player.duration) : t
            Player.seek(target)
            Ui.osd("Jump to " + Theme.timecode(target), "jump", -1)
        }
    }

    function applyJumpFrame() {
        const f = parseInt(frameField.text)
        if (!isNaN(f) && f >= 0) {
            Player.jumpToFrame(f)
            Ui.osd("Jump to frame " + f, "jump", -1)
        }
    }

    component Label2: Text {
        color: Theme.text2
        font.family: Theme.fontFamily
        font.pixelSize: 11
        font.weight: Font.DemiBold
        font.letterSpacing: 0.8
    }

    component InfoRow: Item {
        property string label: ""
        property string value: ""
        width: parent ? parent.width : 100
        height: 26
        Text {
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: parent.label
            color: Theme.text2
            font.family: Theme.fontFamily
            font.pixelSize: 12
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width * 0.62)
            text: parent.value
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 12
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideMiddle
        }
    }

    component CardBg: Rectangle {
        default property alias content: cardInner.data
        width: parent ? parent.width : 100
        radius: 10
        color: Theme.cardBg
        border.width: 1
        border.color: Theme.cardBorder
        implicitHeight: cardInner.childrenRect.height + 12
        Item {
            id: cardInner
            x: 0
            y: 6
            width: parent.width
            height: childrenRect.height
        }
    }

    component PrimaryButton: Rectangle {
        id: btn
        property string label: "Jump to Position"
        signal clicked()
        width: parent ? parent.width : 100
        height: 34
        radius: 8
        color: btnMouse.pressed ? "#0064d2" : (btnMouse.containsMouse ? Theme.accentHover : Theme.accent)
        Text {
            anchors.centerIn: parent
            text: btn.label
            color: "#ffffff"
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
        MouseArea {
            id: btnMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }

    // ---- Header: mode pill + collapse ------------------------------------
    Item {
        id: header
        x: 14
        y: 8
        width: parent.width - 28
        height: 38

        Rectangle {
            id: modePill
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: modeRow.implicitWidth + 26
            height: 32
            radius: 16
            color: modeMouse.pressed ? Theme.rowHover : (modeMouse.containsMouse ? Theme.rowHover : (Theme.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05)))
            border.width: 1
            border.color: Theme.separator

            Row {
                id: modeRow
                anchors.centerIn: parent
                spacing: 7
                Icon { name: root.modeIcon; size: 15; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.modeTitle
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                }
                Rectangle { width: 1; height: 14; color: Theme.divider; anchors.verticalCenter: parent.verticalCenter }
                Icon { name: "chevron-down"; size: 15; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea {
                id: modeMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.cycleMode()
            }
            ToolTip.visible: modeMouse.containsMouse
            ToolTip.delay: 600
            ToolTip.text: "Switch inspector: Jump · Playback Info · Filters · History"
        }

        Rectangle {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 32
            height: 32
            radius: 16
            color: collapseMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent"
            border.width: 1
            border.color: Theme.separator
            Icon { anchors.centerIn: parent; name: "chevron-left"; size: 17; color: Theme.text2 }
            MouseArea {
                id: collapseMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Ui.inspectorOpen = false
            }
        }
    }

    // ---- Panes -----------------------------------------------------------
    Loader {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: 10
        sourceComponent: Ui.inspectorMode === "info" ? infoPane : Ui.inspectorMode === "filters" ? filtersPane : Ui.inspectorMode === "history" ? historyPane : jumpPane
    }

    // ---- Jump ------------------------------------------------------------
    Component {
        id: jumpPane
        ScrollView {
            id: jumpScroll
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            Column {
                x: 14
                width: jumpScroll.availableWidth - 28
                spacing: 10

                Label2 { text: "CURRENT POSITION" }

                CardBg {
                    Column {
                        width: parent.width
                        InfoRow { label: "FPS:"; value: "" + Math.round(Player.fps) }
                        InfoRow { label: "Frame:"; value: "" + Player.currentFrame }
                        InfoRow { label: "Time:"; value: Theme.timecode(Player.position) }
                    }
                }

                Item { width: 1; height: 2 }
                Label2 { text: "JUMP TO" }

                Text {
                    text: "Frame"
                    color: Theme.text2
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
                TextField {
                    id: frameField
                    width: parent.width
                    height: 36
                    color: Theme.text
                    font.family: Theme.monoFamily
                    font.pixelSize: 13
                    selectByMouse: true
                    verticalAlignment: TextInput.AlignVCenter
                    leftPadding: 12
                    rightPadding: 12
                    text: "" + Player.currentFrame
                    background: Rectangle {
                        radius: 8
                        color: Theme.fieldBg
                        border.width: frameField.activeFocus ? 2 : 1
                        border.color: frameField.activeFocus ? Theme.accent : Theme.fieldBorder
                    }
                    onEditingFinished: root.applyJumpFrame()
                    onAccepted: root.applyJumpFrame()
                    Keys.onEscapePressed: {
                        text = "" + Player.currentFrame
                        focus = false
                    }
                }

                Text {
                    text: "Time"
                    color: Theme.text2
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                }
                TextField {
                    id: timeField
                    width: parent.width
                    height: 36
                    color: Theme.text
                    font.family: Theme.monoFamily
                    font.pixelSize: 13
                    selectByMouse: true
                    verticalAlignment: TextInput.AlignVCenter
                    leftPadding: 12
                    rightPadding: 12
                    text: Theme.timecode(Player.position)
                    background: Rectangle {
                        radius: 8
                        color: Theme.fieldBg
                        border.width: timeField.activeFocus ? 2 : 1
                        border.color: timeField.activeFocus ? Theme.accent : Theme.fieldBorder
                    }
                    onEditingFinished: root.applyJumpTime()
                    onAccepted: root.applyJumpTime()
                    Keys.onEscapePressed: {
                        text: Theme.timecode(Player.position)
                        focus = false
                    }
                }

                PrimaryButton {
                    label: "Jump to Position"
                    onClicked: {
                        if (frameField.activeFocus) {
                            root.applyJumpFrame()
                        } else if (timeField.activeFocus) {
                            root.applyJumpTime()
                        } else {
                            // Both fields show the playhead until edited.
                            const t = root.parseTime(timeField.displayText)
                            if (t >= 0)
                                Player.seek(Math.min(t, Player.duration > 0 ? Player.duration : t))
                            Ui.osd("Jump to " + Theme.timecode(Player.position), "jump", -1)
                        }
                        frameField.focus = false
                        timeField.focus = false
                    }
                }
                Item { width: 1; height: 2 }
                Label2 { text: "QUICK ACCESS" }

                Repeater {
                    model: [0, 0.25, 0.5, 0.75]

                    Rectangle {
                        readonly property real at: Player.duration > 0 ? Player.duration * modelData : 0
                        readonly property int frame: Math.round(at * Player.fps)
                        width: parent.width
                        height: 34
                        radius: 8
                        color: quickMouse.pressed ? Theme.rowHover : (quickMouse.containsMouse ? Theme.rowHover : Theme.cardBg)
                        border.width: 1
                        border.color: Theme.cardBorder

                        Text {
                            x: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Frame " + parent.frame
                            color: Theme.text2
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }
                        Text {
                            anchors.right: parent.right
                            anchors.rightMargin: 12
                            anchors.verticalCenter: parent.verticalCenter
                            text: Theme.timecode(parent.at)
                            color: Theme.text
                            font.family: Theme.monoFamily
                            font.pixelSize: 12
                        }
                        MouseArea {
                            id: quickMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Player.jumpToFrame(parent.frame)
                        }
                    }
                }
                Item { width: 1; height: 8 }
            }
        }
    }

    // ---- Playback Info ---------------------------------------------------
    Component {
        id: infoPane
        ScrollView {
            id: infoScroll
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            Column {
                x: 14
                width: infoScroll.availableWidth - 28
                spacing: 10

                Label2 { text: "FILE" }
                CardBg {
                    Column {
                        width: parent.width
                        InfoRow { label: "Title"; value: Player.mediaTitle.length > 0 ? Player.mediaTitle : Player.title }
                        InfoRow { label: "File"; value: Player.fileName }
                        InfoRow { label: "Location"; value: Player.place }
                        InfoRow { label: "Size"; value: root.fileDetails.remote ? "Stream" : Theme.bytes(root.fileDetails.size || 0) }
                        InfoRow { label: "Format"; value: (root.fileDetails.suffix || "—").toUpperCase() }
                    }
                }

                Label2 { text: "VIDEO" }
                CardBg {
                    Column {
                        width: parent.width
                        InfoRow { label: "Resolution"; value: Player.videoWidth + " × " + Player.videoHeight }
                        InfoRow { label: "Quality"; value: Player.quality.length > 0 ? Player.quality : "—" }
                        InfoRow { label: "Codec"; value: Player.videoCodec.length > 0 ? Player.videoCodec.toUpperCase() : "—" }
                        InfoRow { label: "Frame rate"; value: Player.fps.toFixed(2).replace(/\.?0+$/, "") + " fps" }
                        InfoRow { label: "Aspect"; value: Player.videoWidth > 0 && Player.videoHeight > 0 ? (Player.videoWidth / Player.videoHeight).toFixed(2) + " : 1" : "—" }
                        InfoRow { label: "Rotation"; value: Player.rotation + "°" }
                        InfoRow { label: "Hardware decoding"; value: (Prefs.settings["hardwareDecoding"] || "auto") }
                    }
                }

                Label2 { text: "AUDIO" }
                CardBg {
                    Column {
                        width: parent.width
                        InfoRow { label: "Codec"; value: Player.audioCodec.length > 0 ? Player.audioCodec.toUpperCase() : "—" }
                        InfoRow { label: "Tracks"; value: "" + Player.audioTracks.length }
                        InfoRow { label: "Volume"; value: Player.muted ? "Muted" : Player.volume + "%" }
                        InfoRow { label: "Delay"; value: Player.audioDelay.toFixed(2) + " s" }
                    }
                }

                Label2 { text: "SUBTITLES & PLAYBACK" }
                CardBg {
                    Column {
                        width: parent.width
                        InfoRow { label: "Subtitles"; value: Player.subtitleTrack > 0 ? "Track " + Player.subtitleTrack : "Off" }
                        InfoRow { label: "Subtitle delay"; value: Player.subtitleDelay.toFixed(2) + " s" }
                        InfoRow { label: "Duration"; value: Theme.time(Player.duration) }
                        InfoRow { label: "Speed"; value: Theme.speed(Player.speed) }
                        InfoRow { label: "Chapters"; value: "" + Player.chapters.length }
                        InfoRow { label: "Loop"; value: Player.loopFile ? "File" : (Player.loopPlaylist ? "Playlist" : "Off") }
                        InfoRow { label: "Engine"; value: "libmpv (Wild OS Videos)" }
                    }
                }
                Item { width: 1; height: 8 }
            }
        }
    }

    // ---- Filters ---------------------------------------------------------
    Component {
        id: filtersPane
        ScrollView {
            id: filtersScroll
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            Column {
                x: 14
                width: filtersScroll.availableWidth - 28
                spacing: 10

                Label2 { text: "ACTIVE FILTERS" }

                CardBg {
                    Column {
                        width: parent.width
                        InfoRow { label: "Geometry"; value: [Player.crop.length > 0 ? "Crop " + Player.crop : "", Player.rotation > 0 ? "Rotate " + Player.rotation + "°" : ""].filter(s => s.length > 0).join(" · ") || "None" }
                        InfoRow {
                            label: "Audio equalizer"
                            value: {
                                const g = Prefs.settings["eqGains"] || []
                                const active = g.some(v => Math.abs(Number(v)) > 0.01)
                                return active ? (Prefs.settings["eqPreset"] || "Custom") : "Flat (off)"
                            }
                        }
                        InfoRow { label: "Picture"; value: ["brightness", "contrast", "saturation", "gamma", "hue"].filter(k => Number(Prefs.settings[k] || 0) !== 0).length > 0 ? "Adjusted" : "Default" }
                        InfoRow { label: "Deinterlace"; value: Prefs.settings["deinterlace"] === true ? "On" : "Off" }
                        InfoRow { label: "ICC profile"; value: Prefs.settings["iccProfile"] !== false ? "Colour managed" : "Off" }
                    }
                }

                Label2 { text: "VIDEO FILTERS" }
                CardBg {
                    Column {
                        width: parent.width
                        InfoRow { label: "Crop"; value: Player.crop.length > 0 ? Player.crop : "None" }
                        InfoRow { label: "Rotation"; value: Player.rotation + "°" }
                        RowLayout {
                            width: parent.width
                            height: 34
                            spacing: 8
                            Item { width: 4 }
                            Icon { name: "filter"; size: 14; color: Theme.text2; Layout.preferredWidth: 16 }
                            Text { Layout.fillWidth: true; text: "Deinterlace"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12 }
                            Toggle {
                                checked: Prefs.settings["deinterlace"] === true
                                onToggled: v => {
                                    Prefs.setValue("deinterlace", v)
                                    Ui.osd(v ? "Deinterlace on" : "Deinterlace off", "filter", -1)
                                }
                            }
                            Item { width: 4 }
                        }
                        RowLayout {
                            width: parent.width
                            height: 34
                            spacing: 8
                            Item { width: 4 }
                            Icon { name: "palette"; size: 14; color: Theme.text2; Layout.preferredWidth: 16 }
                            Text { Layout.fillWidth: true; text: "Load ICC profile"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12 }
                            Toggle {
                                checked: Prefs.settings["iccProfile"] !== false
                                onToggled: v => Prefs.setValue("iccProfile", v)
                            }
                            Item { width: 4 }
                        }
                    }
                }

                Label2 { text: "AUDIO FILTERS" }
                CardBg {
                    Column {
                        width: parent.width
                        RowLayout {
                            width: parent.width
                            height: 34
                            spacing: 8
                            Item { width: 4 }
                            Icon { name: "eq"; size: 14; color: Theme.text2; Layout.preferredWidth: 16 }
                            Text { Layout.fillWidth: true; text: "10-band equalizer"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12 }
                            Toggle {
                                checked: {
                                    const g = Prefs.settings["eqGains"] || []
                                    return g.some(v => Math.abs(Number(v)) > 0.01)
                                }
                                onToggled: v => {
                                    if (!v) {
                                        const flat = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
                                        Prefs.setValue("eqPreset", "Flat")
                                        Prefs.setValue("eqGains", flat)
                                        Player.setEqualizer(flat)
                                    }
                                }
                            }
                            Item { width: 4 }
                        }
                        Item {
                            width: parent.width
                            height: 34
                            Text {
                                x: 34
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Open the equalizer…"
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Ui.openRight("audio")
                            }
                        }
                    }
                }

                Item { width: 1; height: 2 }
                Label2 { text: "ADD FILTERS" }
                Text {
                    width: parent.width
                    text: "More audio and video filters (FFmpeg/libavfilter) can be added for this session as mpv options, one name=value per line, in Settings › Advanced. Geometry, picture and equalizer settings stay applied until changed."
                    color: Theme.text3
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                    lineHeight: 1.2
                }
                PrimaryButton {
                    label: "Reset Picture Adjustments"
                    onClicked: {
                        for (const k of ["brightness", "contrast", "saturation", "gamma", "hue"])
                            Prefs.setValue(k, 0)
                        Ui.osd("Picture adjustments reset", "refresh", -1)
                    }
                }
                Item { width: 1; height: 8 }
            }
        }
    }

    // ---- History ---------------------------------------------------------
    Component {
        id: historyPane
        Item {
            Column {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 8

                RowLayout {
                    width: parent.width
                    spacing: 8
                    Label2 { text: "PLAYBACK HISTORY" }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: root.historyItems.length + (root.historyItems.length === 1 ? " video" : " videos")
                        color: Theme.text3
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                    Rectangle {
                        visible: root.historyItems.length > 0
                        width: clearLabel.implicitWidth + 16
                        height: 24
                        radius: 7
                        color: clearMouse.containsMouse ? Theme.rowHover : "transparent"
                        Text { id: clearLabel; anchors.centerIn: parent; text: "Clear"; color: Theme.danger; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Positions.clearHistory()
                        }
                    }
                }

                ListView {
                    id: historyList
                    width: parent.width
                    height: parent.height - 36
                    clip: true
                    spacing: 8
                    model: root.historyItems
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: Rectangle {
                        width: historyList.width
                        height: 76
                        radius: 10
                        color: Theme.cardBg
                        border.width: 1
                        border.color: Theme.cardBorder

                        readonly property bool watched: modelData.watched === true
                        readonly property bool missing: modelData.exists === false

                        Column {
                            x: 12
                            width: parent.width - 84
                            y: 9
                            spacing: 3
                            Text {
                                width: parent.width
                                text: modelData.title
                                color: parent.parent.missing ? Theme.text3 : Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                elide: Text.ElideMiddle
                            }
                            Text {
                                width: parent.width
                                text: (parent.parent.missing ? "File missing · " : "") + Theme.dayTime(modelData.at) + " · " + (parent.parent.watched ? "Watched" : Theme.time(modelData.position) + " / " + Theme.time(modelData.duration))
                                color: Theme.text2
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                elide: Text.ElideRight
                            }
                            Rectangle {
                                width: parent.width
                                height: 3
                                radius: 1.5
                                color: Theme.sliderTrack
                                Rectangle {
                                    width: parent.width * Math.max(0, Math.min(1, Number(modelData.progress) || 0))
                                    height: parent.height
                                    radius: 1.5
                                    color: parent.parent.parent.parent.watched ? Theme.success : Theme.accent
                                }
                            }
                        }

                        Row {
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2

                            IconButton {
                                iconName: "play"
                                iconSize: 14
                                buttonSize: 28
                                iconColor: Theme.accent
                                hoverColor: Theme.rowHover
                                tip: "Resume"
                                enabled: !parent.parent.missing
                                onClicked: {
                                    Player.open(modelData.path)
                                    if (Ui.inspectorOpen)
                                        Ui.inspectorOpen = false
                                }
                            }
                            IconButton {
                                iconName: "trash"
                                iconSize: 14
                                buttonSize: 28
                                iconColor: Theme.text2
                                hoverColor: Theme.rowHover
                                tip: "Remove from history"
                                onClicked: Positions.removeHistory(modelData.path)
                            }
                        }
                    }

                    // Empty state.
                    Item {
                        visible: historyList.count === 0
                        width: historyList.width
                        height: 160
                        Column {
                            anchors.centerIn: parent
                            spacing: 8
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "history"; size: 30; color: Theme.text3 }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "No playback history yet"
                                color: Theme.text2
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Videos you play are remembered here, privately on this PC."
                                color: Theme.text3
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                        }
                    }
                }
            }
        }
    }
}
