import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// IINA's Subtitles pane: track picker, load from file or search online,
// local subtitle matches beside the video, delay, and text styling.
ScrollView {
    id: scroll
    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    readonly property var localSubs: {
        return Player.path.length >= 0 ? Player.localSubtitles() : []
    }
    readonly property var swatches: ["#ffffff", "#ffe066", "#7ee787", "#7dd3fc", "#ff9db1", "#ffb454"]
    readonly property var borderLabels: ["None", "Outline", "Box"]

    function fileName(path) {
        const parts = ("" + path).split("/")
        return parts[parts.length - 1]
    }

    component PaneTitle: Row {
        property string icon: ""
        property string label: ""
        spacing: 8
        height: 22
        Icon { name: parent.icon; size: 16; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: parent.label
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }
    }

    Column {
        width: scroll.availableWidth
        spacing: 12

        // ---- Track picker ------------------------------------------------
        GlassCard {
            width: parent.width
            Column {
                width: parent.width

                Repeater {
                    model: [{ id: 0, label: "Off" }].concat(Player.subtitleTracks)

                    Item {
                        width: parent.width
                        height: 30
                        readonly property bool selected: modelData.id === Player.subtitleTrack

                        Rectangle {
                            visible: parent.selected
                            x: 0
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: 20
                            radius: 1.5
                            color: Theme.accent
                        }
                        Text {
                            x: 14
                            width: parent.width - 28
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label
                            color: parent.selected ? Theme.text : Theme.text2
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: parent.selected ? Font.DemiBold : Font.Normal
                            elide: Text.ElideRight
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Player.setSubtitleTrack(modelData.id)
                        }
                    }
                }
                Item {
                    visible: Player.subtitleTracks.length === 0
                    width: parent.width
                    height: 24
                    Text {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: "No subtitle track in this file yet"
                        color: Theme.text3
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
            }
        }

        // ---- Load subtitles ----------------------------------------------
        GlassCard {
            width: parent.width
            Column {
                width: parent.width
                spacing: 8

                Item {
                    x: 12
                    width: parent.width - 24
                    height: 32

                    Row {
                        anchors.fill: parent
                        spacing: 8

                        // Load from file
                        Rectangle {
                            width: (parent.width - 8) / 2
                            height: parent.height
                            radius: 8
                            color: fileMouse.pressed ? Theme.rowHover : (fileMouse.containsMouse ? Theme.rowHover : (Theme.dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.04)))
                            border.width: 1
                            border.color: Theme.separator

                            Row {
                                anchors.centerIn: parent
                                spacing: 6
                                Icon { name: "folder"; size: 15; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Load from File…"
                                    color: Theme.text
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                }
                            }
                            MouseArea {
                                id: fileMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Ui.openSubtitleFileRequested()
                            }
                        }

                        // Search OpenSubtitles
                        Rectangle {
                            width: (parent.width - 8) / 2
                            height: parent.height
                            radius: 8
                            color: searchMouse.pressed ? "#0064d2" : (searchMouse.containsMouse ? Theme.accentHover : Theme.accent)

                            Row {
                                anchors.centerIn: parent
                                spacing: 6
                                Icon { name: "globe"; size: 15; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Search Online…"
                                    color: "#ffffff"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                }
                            }
                            MouseArea {
                                id: searchMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Ui.openSubtitleSearch()
                            }
                        }
                    }
                }

                // Local matches beside the video.
                Item {
                    x: 14
                    width: parent.width - 28
                    height: 18
                    Row {
                        anchors.left: parent.left
                        spacing: 6
                        Icon { name: "search"; size: 12; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Matching subtitles beside the video"
                            color: Theme.text2
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                        }
                    }
                }
                Item {
                    visible: scroll.localSubs.length === 0
                    x: 14
                    width: parent.width - 28
                    height: 18
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "None found — IINA-style names like Movie.en.srt or Movie.srt are picked up automatically"
                        color: Theme.text3
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                        elide: Text.ElideRight
                        width: parent.width
                    }
                }
                Repeater {
                    model: scroll.localSubs

                    Rectangle {
                        x: 12
                        width: parent.width - 24
                        height: 28
                        radius: 7
                        color: localMouse.containsMouse ? Theme.rowHover : "transparent"

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            spacing: 8
                            Icon { name: "subtitles"; size: 13; color: Theme.text2; Layout.preferredWidth: 14 }
                            Text {
                                Layout.fillWidth: true
                                text: scroll.fileName(modelData)
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                elide: Text.ElideMiddle
                            }
                            Text { text: "Add"; color: Theme.accent; font.family: Theme.fontFamily; font.pixelSize: 11; font.weight: Font.DemiBold }
                        }
                        MouseArea {
                            id: localMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Player.addSubtitleFile(modelData)
                        }
                    }
                }

                Row {
                    x: 14
                    width: parent.width - 28
                    spacing: 6
                    Icon { name: "globe"; size: 11; color: Theme.text3; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "OpenSubtitles · free, no account needed"
                        color: Theme.text3
                        font.family: Theme.fontFamily
                        font.pixelSize: 10
                    }
                }
                Item { width: 1; height: 2 }
            }
        }

        // ---- Subtitle delay ----------------------------------------------
        GlassCard {
            width: parent.width
            Column {
                x: 14
                width: parent.width - 28
                spacing: 4

                RowLayout {
                    width: parent.width
                    spacing: 8
                    Icon { name: "clock"; size: 16; color: Theme.text2; Layout.preferredWidth: 16 }
                    Text {
                        Layout.fillWidth: true
                        text: "Subtitle Delay"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: (Player.subtitleDelay > 0 ? "+" : "") + Player.subtitleDelay.toFixed(2) + "s"
                        color: Theme.text2
                        font.family: Theme.monoFamily
                        font.pixelSize: 11
                    }
                }
                IinaSlider {
                    width: parent.width
                    from: -10
                    to: 10
                    stepSize: 0.05
                    value: Player.subtitleDelay
                    resetOnDoubleClick: true
                    resetTo: 0
                    onMoved: v => Player.subtitleDelay = Math.round(v * 100) / 100
                    onEditingFinished: Ui.osd("Subtitle delay " + (Player.subtitleDelay > 0 ? "+" : "") + Player.subtitleDelay.toFixed(2) + "s", "clock", -1)
                }
                Item {
                    width: parent.width
                    height: 14
                    Text { anchors.left: parent.left; text: "−10s"; color: Theme.text3; font.family: Theme.fontFamily; font.pixelSize: 10 }
                    Text { anchors.right: parent.right; text: "+10s"; color: Theme.text3; font.family: Theme.fontFamily; font.pixelSize: 10 }
                }
            }
        }

        // ---- Text style --------------------------------------------------
        GlassCard {
            width: parent.width
            Column {
                x: 14
                width: parent.width - 28
                spacing: 8

                PaneTitle { icon: "text"; label: "Text Style" }

                RowLayout {
                    width: parent.width
                    spacing: 8
                    Text { text: "Size"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12; Layout.preferredWidth: 56 }
                    IinaSlider {
                        Layout.fillWidth: true
                        from: 20
                        to: 120
                        stepSize: 1
                        value: Prefs.settings["subFontSize"] || 55
                        onMoved: v => Prefs.setValue("subFontSize", Math.round(v))
                        onEditingFinished: Ui.osd("Subtitle size " + Math.round(Prefs.settings["subFontSize"] || 55), "text", -1)
                    }
                    Text {
                        text: Math.round(Prefs.settings["subFontSize"] || 55)
                        color: Theme.text
                        font.family: Theme.monoFamily
                        font.pixelSize: 11
                        Layout.preferredWidth: 30
                        horizontalAlignment: Text.AlignRight
                    }
                }

                RowLayout {
                    width: parent.width
                    spacing: 8
                    Text { text: "Colour"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12; Layout.preferredWidth: 56 }
                    Row {
                        spacing: 6
                        Repeater {
                            model: scroll.swatches
                            Rectangle {
                                width: 20
                                height: 20
                                radius: 10
                                color: modelData
                                border.width: (Prefs.settings["subColor"] || "#ffffff").toLowerCase() === modelData ? 2 : 1
                                border.color: (Prefs.settings["subColor"] || "#ffffff").toLowerCase() === modelData ? Theme.accent : Qt.rgba(1, 1, 1, 0.24)
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -3
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Prefs.setValue("subColor", modelData)
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    width: parent.width
                    spacing: 8
                    Text { text: "Border"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12; Layout.preferredWidth: 56 }
                    SegmentedControl {
                        Layout.fillWidth: true
                        segmentHeight: 24
                        fontSize: 11
                        options: scroll.borderLabels
                        currentIndex: Number(Prefs.settings["subBorderStyle"] || 1)
                        onActivated: index => Prefs.setValue("subBorderStyle", index)
                    }
                }

                RowLayout {
                    visible: Number(Prefs.settings["subBorderStyle"] || 1) === 1
                    width: parent.width
                    spacing: 8
                    Text { text: "Outline"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12; Layout.preferredWidth: 56 }
                    IinaSlider {
                        Layout.fillWidth: true
                        from: 0
                        to: 8
                        stepSize: 0.5
                        value: Prefs.settings["subBorderSize"] ?? 3
                        onMoved: v => Prefs.setValue("subBorderSize", v)
                    }
                    Text {
                        text: Number(Prefs.settings["subBorderSize"] ?? 3).toFixed(1) + "px"
                        color: Theme.text
                        font.family: Theme.monoFamily
                        font.pixelSize: 11
                        Layout.preferredWidth: 40
                        horizontalAlignment: Text.AlignRight
                    }
                }

                RowLayout {
                    width: parent.width
                    spacing: 8
                    Text { text: "Position"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12; Layout.preferredWidth: 56 }
                    IinaSlider {
                        Layout.fillWidth: true
                        from: 0
                        to: 100
                        stepSize: 1
                        value: Prefs.settings["subVerticalPosition"] ?? 100
                        onMoved: v => Prefs.setValue("subVerticalPosition", Math.round(v))
                    }
                    Text {
                        text: Math.round(Prefs.settings["subVerticalPosition"] ?? 100) + "%"
                        color: Theme.text
                        font.family: Theme.monoFamily
                        font.pixelSize: 11
                        Layout.preferredWidth: 36
                        horizontalAlignment: Text.AlignRight
                    }
                }

                Text {
                    width: parent.width
                    text: "Font " + (Prefs.settings["subFont"] || "Inter") + " · styles for ASS/SSA subtitles are kept as authored. More options in Settings › Subtitles."
                    color: Theme.text3
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    wrapMode: Text.Wrap
                }
            }
        }
    }
}
