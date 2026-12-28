import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// IINA's Audio pane: audio track picker, audio delay, the 10-band graphic
// equalizer with presets, and the current audio format.
ScrollView {
    id: scroll
    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    readonly property var presets: ({
        "Flat": [0, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        "Rock": [5, 4, 2, -1, -2, -1, 2, 4, 5, 5],
        "Pop": [-1, 2, 4, 4, 2, -1, -1, 2, 3, 3],
        "Jazz": [3, 2, 1, 2, -2, -2, 0, 2, 3, 4],
        "Classical": [4, 3, 2, 0, -1, -1, 0, 2, 3, 5],
        "Bass Boost": [7, 6, 5, 3, 1, 0, 0, 0, 0, 0],
        "Vocal": [-2, -1, 0, 2, 4, 4, 3, 1, 0, -1]
    })
    readonly property var presetNames: ["Flat", "Rock", "Pop", "Jazz", "Classical", "Bass Boost", "Vocal", "Custom"]
    readonly property var bands: ["31", "62", "125", "250", "500", "1K", "2K", "4K", "8K", "16K"]
    readonly property string preset: Prefs.settings["eqPreset"] || "Flat"
    readonly property var gains: {
        const g = Prefs.settings["eqGains"] || []
        const out = []
        for (let i = 0; i < 10; ++i)
            out.push(Number(g[i] || 0))
        return out
    }

    function applyPreset(name) {
        Prefs.setValue("eqPreset", name)
        if (name === "Custom" || !presets[name])
            return
        const g = presets[name].slice(0)
        Prefs.setValue("eqGains", g)
        Player.setEqualizer(g)
        Ui.osd("Equalizer: " + name, "eq", -1)
    }

    function setBand(index, value) {
        const g = gains.slice(0)
        g[index] = value
        Prefs.setValue("eqPreset", "Custom")
        Prefs.setValue("eqGains", g)
        Player.setEqualizer(g)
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

        // ---- Audio Track -------------------------------------------------
        GlassCard {
            width: parent.width
            Column {
                width: parent.width

                Item {
                    width: parent.width
                    height: 26
                    Text {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Audio Track"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                }

                Repeater {
                    model: Player.audioTracks

                    Item {
                        width: parent.width
                        height: 30
                        readonly property bool selected: modelData.id === Player.audioTrack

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
                            text: modelData.label + (parent.selected ? "  ·  Default" : "")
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
                            onClicked: Player.setAudioTrack(modelData.id)
                        }
                    }
                }
                Item {
                    visible: Player.audioTracks.length === 0
                    width: parent.width
                    height: 28
                    Text {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: "This video has no sound"
                        color: Theme.text3
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
                Rectangle { x: 0; width: parent.width; height: 1; color: Theme.separator }
                Item {
                    width: parent.width
                    height: 30
                    Text {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Add External Audio Track…"
                        color: Theme.accent
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Ui.openAudioFileRequested()
                    }
                }
            }
        }

        // ---- Audio Delay -------------------------------------------------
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
                        text: "Audio Delay"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        text: (Player.audioDelay > 0 ? "+" : "") + Player.audioDelay.toFixed(2) + "s"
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
                    value: Player.audioDelay
                    resetOnDoubleClick: true
                    resetTo: 0
                    onMoved: v => Player.audioDelay = Math.round(v * 100) / 100
                    onEditingFinished: Ui.osd("Audio delay " + (Player.audioDelay > 0 ? "+" : "") + Player.audioDelay.toFixed(2) + "s", "clock", -1)
                }
                Item {
                    width: parent.width
                    height: 14
                    Text { anchors.left: parent.left; text: "−10s"; color: Theme.text3; font.family: Theme.fontFamily; font.pixelSize: 10 }
                    Text { anchors.right: parent.right; text: "+10s"; color: Theme.text3; font.family: Theme.fontFamily; font.pixelSize: 10 }
                }
            }
        }

        // ---- Equalizer ---------------------------------------------------
        GlassCard {
            width: parent.width
            Column {
                width: parent.width
                spacing: 8

                RowLayout {
                    x: 14
                    width: parent.width - 28
                    spacing: 8
                    Icon { name: "eq"; size: 16; color: Theme.text2; Layout.preferredWidth: 16 }
                    Text {
                        Layout.fillWidth: true
                        text: "Equalizer"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    IconButton {
                        iconName: "refresh"
                        iconSize: 13
                        buttonSize: 24
                        iconColor: Theme.text2
                        hoverColor: Theme.rowHover
                        tip: "Reset equalizer"
                        onClicked: scroll.applyPreset("Flat")
                    }
                }

                // Preset chips, wrapping onto a second line as needed.
                Flow {
                    x: 14
                    width: parent.width - 28
                    spacing: 5

                    Repeater {
                        model: scroll.presetNames

                        Rectangle {
                            readonly property bool selected: scroll.preset === modelData
                            width: chipLabel.implicitWidth + 16
                            height: 22
                            radius: 11
                            color: selected ? Theme.accent : (chipMouse.containsMouse ? Theme.rowHover : Theme.chipBg)

                            Text {
                                id: chipLabel
                                anchors.centerIn: parent
                                text: modelData
                                color: selected ? "#ffffff" : Theme.text2
                                font.family: Theme.fontFamily
                                font.pixelSize: 10
                                font.weight: selected ? Font.DemiBold : Font.Normal
                            }
                            MouseArea {
                                id: chipMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: scroll.applyPreset(modelData)
                            }
                        }
                    }
                }

                // Ten bands.
                Item {
                    x: 8
                    width: parent.width - 16
                    height: 112

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        spacing: Math.max(0, (parent.width - 10 * 30) / 9)

                        Repeater {
                            model: 10

                            EqBand {
                                label: scroll.bands[index]
                                value: scroll.gains[index]
                                onMoved: v => scroll.setBand(index, v)
                            }
                        }
                    }
                }

                // Numeric summary of the chosen preset.
                Text {
                    x: 14
                    width: parent.width - 28
                    text: {
                        const g = scroll.gains
                        const active = g.some(v => Math.abs(v) > 0.01)
                        if (!active)
                            return "Flat — all bands at 0 dB"
                        const max = Math.max.apply(null, g)
                        const min = Math.min.apply(null, g)
                        return scroll.preset + " — " + (max > 0 ? "+" + max : "0") + " dB to " + (min < 0 ? min : "0") + " dB"
                    }
                    color: Theme.text3
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }
        }

        // ---- Audio format ------------------------------------------------
        GlassCard {
            width: parent.width
            Column {
                x: 14
                width: parent.width - 28
                spacing: 5

                PaneTitle { icon: "audio"; label: "Output" }
                GridLayout {
                    width: parent.width
                    columns: 2
                    columnSpacing: 12
                    rowSpacing: 4

                    Text { text: "Codec"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    Text { Layout.fillWidth: true; text: Player.audioCodec.length > 0 ? Player.audioCodec.toUpperCase() : "—"; color: Theme.text; font.family: Theme.monoFamily; font.pixelSize: 11; horizontalAlignment: Text.AlignRight }
                    Text { text: "Volume"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    Text { Layout.fillWidth: true; text: (Player.muted ? "Muted" : Player.volume + "%"); color: Theme.text; font.family: Theme.monoFamily; font.pixelSize: 11; horizontalAlignment: Text.AlignRight }
                    Text { text: "Output"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                    Text { Layout.fillWidth: true; text: "System default (PipeWire / PulseAudio)"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight }
                }
            }
        }
    }
}
