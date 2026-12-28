import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// Online subtitle search, IINA's "Find Online Subtitles": queries the free
// OpenSubtitles REST API with the video's name (or anything you type),
// lists matching subtitle files with language, release and download count,
// and loads the chosen one straight into the player. No account is needed.
Rectangle {
    id: root

    visible: Ui.subtitleSearchOpen
    anchors.fill: parent
    z: 90
    color: Theme.scrim

    property var results: []
    property string status: ""
    property bool searching: false
    property string query: ""
    property string language: Prefs.settings["subLanguage"] || "eng"
    property int searchSerial: 0

    readonly property var languages: [
        { code: "all", label: "All" },
        { code: "eng", label: "English" },
        { code: "spa", label: "Spanish" },
        { code: "fre", label: "French" },
        { code: "ger", label: "German" },
        { code: "por", label: "Portuguese" },
        { code: "ita", label: "Italian" },
        { code: "pol", label: "Polish" },
        { code: "rus", label: "Russian" },
        { code: "chi", label: "Chinese" },
        { code: "ara", label: "Arabic" },
        { code: "hin", label: "Hindi" }
    ]

    readonly property var localSubs: {
        Player.path
        return Player.localSubtitles()
    }

    function startSearch() {
        if (Prefs.settings["pluginOnlineSubtitles"] === false) {
            status = "Online subtitle search is switched off in Settings › Subtitles (or Plugins)."
            return
        }
        const q = query.trim()
        if (q.length === 0) {
            status = "Type something to search for."
            return
        }
        searchSerial++
        const serial = searchSerial
        searching = true
        results = []
        status = "Searching OpenSubtitles for “" + q + "”…"
        Player.searchOnlineSubtitles(q, language)
    }

    function fileName(path) {
        const parts = ("" + path).split("/")
        return parts[parts.length - 1]
    }

    function formatCount(count) {
        const n = parseInt(count)
        if (isNaN(n))
            return ""
        if (n >= 1000000)
            return (Math.round(n / 100000) / 10) + "M"
        if (n >= 1000)
            return (Math.round(n / 100) / 10) + "k"
        return "" + n
    }

    Connections {
        target: Player
        function onFileChanged() {
            if (root.visible && !root.searching && root.results.length === 0 && Player.path.length > 0) {
                root.query = Player.mediaTitle.length > 0 ? Player.mediaTitle : Player.title.replace(/[._]+/g, " ")
                root.startSearch()
            }
        }
        function onOnlineSubtitlesFound(found) {
            if (!root.visible)
                return
            root.results = found
            root.searching = false
            root.status = found.length + (found.length === 1 ? " subtitle found" : " subtitles found") + " — choose one to load it beside the video"
        }
        function onOnlineSubtitlesFailed(message) {
            if (!root.visible)
                return
            root.searching = false
            root.status = message
        }
    }

    onVisibleChanged: {
        if (visible) {
            query = Player.mediaTitle.length > 0 ? Player.mediaTitle : Player.title.replace(/[._]+/g, " ")
            results = []
            status = ""
            if (Player.path.length > 0)
                startSearch()
        } else {
            searching = false
            searchField.focus = false
        }
    }
    onQueryChanged: {} // editable without resetting

    // Scrim closes the sheet.
    MouseArea {
        anchors.fill: parent
        onClicked: Ui.subtitleSearchOpen = false
    }

    Rectangle {
        id: sheet
        anchors.centerIn: parent
        width: Math.min(620, parent.width - 60)
        height: Math.min(600, parent.height - 56)
        radius: 14
        color: Theme.paneBg
        border.width: 1
        border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)
        clip: true

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onWheel: w => w.accepted = true }

        // Header.
        Item {
            id: header
            x: 20
            y: 16
            width: parent.width - 40
            height: 34

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 9
                Rectangle {
                    width: 30
                    height: 30
                    radius: 8
                    color: Theme.accentSoft
                    Icon { anchors.centerIn: parent; name: "globe"; size: 17; color: Theme.accent }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0
                    Text { text: "Find Online Subtitles"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 16; font.weight: Font.Bold }
                    Text { text: "OpenSubtitles · free · no account"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 11 }
                }
            }

            IconButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                iconName: "close"
                iconSize: 15
                buttonSize: 28
                iconColor: Theme.text2
                hoverColor: Theme.rowHover
                tip: "Close"
                onClicked: Ui.subtitleSearchOpen = false
            }
        }

        // Search row.
        Item {
            id: searchArea
            x: 20
            y: 62
            width: parent.width - 40
            height: 102

            RowLayout {
                y: 0
                width: parent.width
                height: 36
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    height: 36
                    radius: 9
                    color: Theme.fieldBg
                    border.width: 1
                    border.color: searchField.activeFocus ? Theme.accent : Theme.fieldBorder

                    Icon { x: 11; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 15; color: Theme.text2 }
                    TextInput {
                        id: searchField
                        anchors.left: parent.left
                        anchors.leftMargin: 34
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.query
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        selectByMouse: true
                        clip: true
                        onTextEdited: root.query = text
                        onAccepted: root.startSearch()
                    }
                }
                Rectangle {
                    height: 36
                    width: goRow.implicitWidth + 28
                    radius: 9
                    color: goMouse.pressed ? "#0064d2" : (goMouse.containsMouse ? Theme.accentHover : Theme.accent)
                    opacity: root.searching ? 0.7 : 1
                    Row {
                        id: goRow
                        anchors.centerIn: parent
                        spacing: 6
                        Icon { name: "search"; size: 14; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: root.searching ? "Searching…" : "Search"; color: "#ffffff"; font.family: Theme.fontFamily; font.pixelSize: 13; font.weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: goMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: if (!root.searching) root.startSearch()
                    }
                }
            }

            // Language chips.
            Flow {
                y: 46
                width: parent.width
                spacing: 5
                Repeater {
                    model: root.languages
                    Rectangle {
                        readonly property bool selected: root.language === modelData.code
                        width: langLabel.implicitWidth + 16
                        height: 24
                        radius: 12
                        color: selected ? Theme.accent : (langMouse.containsMouse ? Theme.rowHover : Theme.chipBg)
                        Text { id: langLabel; anchors.centerIn: parent; text: modelData.label; color: selected ? "#ffffff" : Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: selected ? Font.DemiBold : Font.Normal }
                        MouseArea {
                            id: langMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.language = modelData.code
                                if (root.query.trim().length > 0)
                                    root.startSearch()
                            }
                        }
                    }
                }
            }
        }

        // Status line.
        Text {
            id: statusText
            x: 22
            y: 172
            width: parent.width - 44
            text: root.status.length > 0 ? root.status : (root.localSubs.length > 0 ? "Matching subtitles were found beside the video too." : "Results come from OpenSubtitles and are loaded straight into the player.")
            color: root.searching ? Theme.accent : Theme.text2
            font.family: Theme.fontFamily
            font.pixelSize: 12
            elide: Text.ElideRight
        }

        // Results list.
        ListView {
            id: resultList
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 196
            anchors.bottom: parent.bottom
            anchors.leftMargin: 16
            anchors.rightMargin: 16
            anchors.bottomMargin: 14
            clip: true
            spacing: 6
            model: root.results
            boundsBehavior: Flickable.StopAtBounds
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

            delegate: Rectangle {
                width: resultList.width
                height: resCol.implicitHeight + 20
                radius: 10
                color: resHover.hovered ? Theme.rowBg : (Theme.dark ? Qt.rgba(1, 1, 1, 0.04) : Qt.rgba(0, 0, 0, 0.025))
                border.width: 1
                border.color: Theme.cardBorder

                HoverHandler { id: resHover }

                Column {
                    id: resCol
                    x: 14
                    width: parent.width - 130
                    y: 10
                    spacing: 3
                    Text {
                        width: parent.width
                        text: modelData.name
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        elide: Text.ElideMiddle
                    }
                    Text {
                        width: parent.width
                        text: [modelData.release.length > 0 ? modelData.release : "—", (modelData.format || "srt").toUpperCase(), (modelData.language || "").toUpperCase()].join("  ·  ")
                        color: Theme.text2
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        elide: Text.ElideRight
                    }
                    Row {
                        spacing: 5
                        Icon { name: "download"; size: 11; color: Theme.text3; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: root.formatCount(modelData.downloads) + " downloads"
                            color: Theme.text3
                            font.family: Theme.fontFamily
                            font.pixelSize: 10
                        }
                    }
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: dlRow.implicitWidth + 22
                    height: 30
                    radius: 8
                    color: dlMouse.pressed ? "#0064d2" : (dlMouse.containsMouse ? Theme.accentHover : Theme.accent)

                    Row {
                        id: dlRow
                        anchors.centerIn: parent
                        spacing: 5
                        Icon { name: "download"; size: 13; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "Download"; color: "#ffffff"; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: dlMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Player.downloadSubtitle(modelData.url, modelData.name)
                            Ui.subtitleSearchOpen = false
                        }
                    }
                }
            }

            // Busy placeholder.
            Item {
                visible: root.searching && resultList.count === 0
                width: resultList.width
                height: 120
                Column {
                    anchors.centerIn: parent
                    spacing: 8
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "globe"; size: 28; color: Theme.text3 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Asking OpenSubtitles…"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                }
            }

            // Empty placeholder.
            Item {
                visible: !root.searching && resultList.count === 0 && root.status.length > 0
                width: resultList.width
                height: 120
                Column {
                    anchors.centerIn: parent
                    spacing: 6
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; name: "search"; size: 26; color: Theme.text3 }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: Math.min(implicitWidth, resultList.width - 40)
                        horizontalAlignment: Text.AlignHCenter
                        text: "Try fewer words, the original title, or another language."
                        color: Theme.text2
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        wrapMode: Text.Wrap
                    }
                }
            }
        }
    }
}
