import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// IINA's Video pane: track list, aspect ratio, crop, rotation, speed,
// hardware decoding and the picture adjustments.
ScrollView {
    id: scroll
    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    readonly property var aspectValues: ["", "4:3", "16:9", "16:10", "21:9"]
    readonly property var aspectLabels: ["Default", "4:3", "16:9", "16:10", "21:9"]

    function aspectIndex(value) {
        const i = aspectValues.indexOf(value)
        return i < 0 ? 0 : i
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

    component AdjustRow: Column {
        id: ar
        property string icon: "sun"
        property string label: "Brightness"
        property string prefKey: "brightness"
        readonly property real current: Number(Prefs.settings[ar.prefKey] || 0)

        width: parent.width
        spacing: 2

        RowLayout {
            width: parent.width
            spacing: 8
            Icon { name: ar.icon; size: 15; color: Theme.text2; Layout.preferredWidth: 16 }
            Text {
                Layout.fillWidth: true
                text: ar.label
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: 12
                elide: Text.ElideRight
            }
            Text {
                text: (ar.current > 0 ? "+" : "") + Math.round(ar.current)
                color: ar.current === 0 ? Theme.text3 : Theme.text2
                font.family: Theme.monoFamily
                font.pixelSize: 11
                Layout.preferredWidth: 34
                horizontalAlignment: Text.AlignRight
            }
        }
        IinaSlider {
            width: parent.width
            from: -100
            to: 100
            stepSize: 1
            value: ar.current
            resetOnDoubleClick: true
            resetTo: 0
            onMoved: v => Prefs.setValue(ar.prefKey, Math.round(v))
            onEditingFinished: Ui.osd(ar.label + " " + (ar.current > 0 ? "+" : "") + Math.round(ar.current), ar.icon, (ar.current + 100) / 200)
        }
    }

    Column {
        width: scroll.availableWidth
        spacing: 12

        // ---- Tracks ------------------------------------------------------
        GlassCard {
            width: parent.width
            Column {
                width: parent.width

                Item {
                    width: parent.width
                    height: 28
                    Text {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: "<None>"
                        color: Theme.text3
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                    }
                }
                Rectangle { x: 0; width: parent.width; height: 1; color: Theme.separator }
                Item {
                    width: parent.width
                    height: 30

                    Rectangle {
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
                        text: (Player.mediaTitle.length > 0 ? Player.mediaTitle : "No Title")
                              + " (" + (Player.videoCodec.length > 0 ? Player.videoCodec : "video")
                              + ", " + Player.videoWidth + "×" + Player.videoHeight
                              + ", " + Math.round(Player.fps) + "fps, Default)"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        elide: Text.ElideRight
                    }
                }
                Rectangle { x: 0; width: parent.width; height: 1; color: Theme.separator }
                Item {
                    width: parent.width
                    height: 26
                    Text {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: Player.audioTracks.length + (Player.audioTracks.length === 1 ? " audio track" : " audio tracks")
                              + " · " + Player.subtitleTracks.length + (Player.subtitleTracks.length === 1 ? " subtitle track" : " subtitle tracks")
                        color: Theme.text3
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }
                }
            }
        }

        // ---- Aspect Ratio / Crop / Rotation -------------------------------
        GlassCard {
            width: parent.width
            Column {
                width: parent.width
                spacing: 9

                Column {
                    x: 14
                    width: parent.width - 28
                    spacing: 6
                    PaneTitle { icon: "aspect"; label: "Aspect Ratio" }
                    SegmentedControl {
                        width: parent.width
                        segmentHeight: 26
                        fontSize: 12
                        options: scroll.aspectLabels
                        currentIndex: scroll.aspectIndex(Player.aspect)
                        onActivated: index => Player.aspect = scroll.aspectValues[index]
                    }
                }
                Column {
                    x: 14
                    width: parent.width - 28
                    spacing: 6
                    PaneTitle { icon: "crop"; label: "Crop" }
                    SegmentedControl {
                        width: parent.width
                        segmentHeight: 26
                        fontSize: 12
                        options: ["None", "4:3", "16:9", "16:10", "21:9"]
                        currentIndex: {
                            const i = ["4:3", "16:9", "16:10", "21:9"].indexOf(Player.crop)
                            return i < 0 ? 0 : i + 1
                        }
                        onActivated: index => Player.crop = index === 0 ? "" : ["4:3", "16:9", "16:10", "21:9"][index - 1]
                    }
                }
                Column {
                    x: 14
                    width: parent.width - 28
                    spacing: 6
                    PaneTitle { icon: "rotate"; label: "Rotation" }
                    SegmentedControl {
                        width: parent.width
                        segmentHeight: 26
                        fontSize: 12
                        options: ["0°", "90°", "180°", "270°"]
                        currentIndex: [0, 90, 180, 270].indexOf(Player.rotation)
                        onActivated: index => Player.rotation = [0, 90, 180, 270][index]
                    }
                }
            }
        }

        // ---- Speed -------------------------------------------------------
        GlassCard {
            width: parent.width
            Column {
                x: 14
                width: parent.width - 28
                spacing: 4

                PaneTitle { icon: "speed"; label: "Speed" }

                RowLayout {
                    width: parent.width
                    spacing: 10

                    Column {
                        Layout.fillWidth: true
                        spacing: 0

                        IinaSlider {
                            width: parent.width
                            from: 0
                            to: 1
                            value: Math.log(Math.max(0.25, Math.min(16, Player.speed)) / 0.25) / Math.log(64)
                            resetOnDoubleClick: true
                            resetTo: Math.log(1 / 0.25) / Math.log(64)
                            onMoved: v => {
                                const sp = 0.25 * Math.pow(64, v)
                                Player.speed = Math.round(sp * 20) / 20
                            }
                            onEditingFinished: Ui.osd("Speed " + Theme.speed(Player.speed), "speed", Math.log(Math.max(0.25, Math.min(16, Player.speed)) / 0.25) / Math.log(64))
                        }
                        Item {
                            width: parent.width
                            height: 16
                            Repeater {
                                model: [
                                    { at: 0, label: "0.25×" },
                                    { at: 0.3333, label: "1×" },
                                    { at: 0.6667, label: "4×" },
                                    { at: 1, label: "16×" }
                                ]
                                Text {
                                    x: modelData.at * (parent.width - implicitWidth)
                                    text: modelData.label
                                    color: Theme.text2
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                }
                            }
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 46
                        Layout.preferredHeight: 28
                        radius: 7
                        color: Theme.fieldBg
                        border.width: 1
                        border.color: Theme.fieldBorder
                        Text {
                            anchors.centerIn: parent
                            text: Theme.speed(Player.speed)
                            color: Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.weight: Font.Medium
                        }
                    }
                    IconButton {
                        visible: Math.abs(Player.speed - 1) > 0.001
                        iconName: "refresh"
                        iconSize: 14
                        buttonSize: 26
                        iconColor: Theme.text2
                        hoverColor: Theme.rowHover
                        tip: "Normal speed"
                        onClicked: Player.speed = 1
                    }
                }
            }
        }

        // ---- Hardware decoding -------------------------------------------
        GlassCard {
            width: parent.width
            Column {
                width: parent.width
                Item {
                    width: parent.width
                    height: 32
                    SettingRow {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "chip"
                        title: "Hardware Decoding"
                        spacing: 6
                        Toggle {
                            checked: (Prefs.settings["hardwareDecoding"] || "auto") !== "disabled"
                            onToggled: v => Prefs.setValue("hardwareDecoding", v ? "auto" : "disabled")
                        }
                    }
                }
                Text {
                    x: 14
                    width: parent.width - 28
                    visible: (Prefs.settings["hardwareDecoding"] || "auto") === "auto"
                    text: "Decode with the GPU when the driver supports it. Switch off if the picture shows artefacts; change between Auto and Auto (Copy) in Settings › Video."
                    color: Theme.text3
                    font.family: Theme.fontFamily
                    font.pixelSize: 10
                    wrapMode: Text.Wrap
                }
            }
        }

        // ---- Picture adjustments -----------------------------------------
        GlassCard {
            width: parent.width
            Column {
                x: 14
                width: parent.width - 28
                spacing: 8

                AdjustRow { icon: "sun"; label: "Brightness"; prefKey: "brightness" }
                AdjustRow { icon: "contrast"; label: "Contrast"; prefKey: "contrast" }
                AdjustRow { icon: "palette"; label: "Saturation"; prefKey: "saturation" }
                AdjustRow { icon: "brightness"; label: "Gamma"; prefKey: "gamma" }
                AdjustRow { icon: "palette"; label: "Hue"; prefKey: "hue" }

                Item { width: 1; height: 2 }
                Rectangle {
                    width: parent.width
                    height: 28
                    radius: 7
                    color: resetMouse.containsMouse ? Theme.rowHover : "transparent"

                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Icon { name: "refresh"; size: 13; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Reset Picture Adjustments"
                            color: Theme.text2
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }
                    }
                    MouseArea {
                        id: resetMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            for (const k of ["brightness", "contrast", "saturation", "gamma", "hue"])
                                Prefs.setValue(k, 0)
                            Ui.osd("Picture adjustments reset", "refresh", -1)
                        }
                    }
                }
            }
        }
    }
}
