import QtQuick
import QtQuick.Controls

// IINA 1.5's Layout pane: theme, Liquid Glass switches, compact interface,
// edge-to-edge video, aspect locking, OSC position and sidebar positions.
ScrollView {
    id: scroll
    contentWidth: availableWidth
    clip: true
    ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

    Column {
        width: scroll.availableWidth
        spacing: 12

        // ---- Theme + Liquid Glass ---------------------------------------
        GlassCard {
            width: parent.width
            Column {
                width: parent.width
                spacing: 2

                Item {
                    width: parent.width
                    height: 38

                    SettingRow {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "contrast"
                        title: "Theme"
                        spacing: 8

                        SegmentedControl {
                            width: 150
                            segmentHeight: 24
                            fontSize: 12
                            options: ["Dark", "Light", "Auto"]
                            currentIndex: Prefs.settings["theme"] === "light" ? 1 : (Prefs.settings["theme"] === "auto" ? 2 : 0)
                            onActivated: index => Prefs.setValue("theme", ["dark", "light", "auto"][index])
                        }
                    }
                }

                // "Liquid Glass" sub-heading.
                Row {
                    x: 14
                    height: 26
                    spacing: 7
                    Icon { name: "glass-layers"; size: 15; color: Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Liquid Glass"
                        color: Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.weight: Font.Medium
                    }
                }

                Item {
                    width: parent.width
                    height: 26
                    SettingRow {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 20
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "monitor"
                        title: "On Screen Display"
                        spacing: 6
                        Toggle {
                            checked: Prefs.settings["liquidOsd"] !== false
                            onToggled: v => Prefs.setValue("liquidOsd", v)
                        }
                    }
                }
                Item {
                    width: parent.width
                    height: 26
                    SettingRow {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 20
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "compact"
                        title: "On Screen Controller"
                        spacing: 6
                        Toggle {
                            checked: Prefs.settings["liquidOsc"] !== false
                            onToggled: v => Prefs.setValue("liquidOsc", v)
                        }
                    }
                }
                Item {
                    width: parent.width
                    height: 30
                    SettingRow {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 20
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "sidebar-right"
                        title: "Sidebar"
                        spacing: 6
                        Toggle {
                            checked: Prefs.settings["liquidSidebar"] !== false
                            onToggled: v => Prefs.setValue("liquidSidebar", v)
                        }
                    }
                }
            }
        }

        // ---- Compact Interface ------------------------------------------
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
                        icon: "layout-lines"
                        title: "Compact Interface"
                        spacing: 6
                        Toggle {
                            checked: Prefs.settings["compactInterface"] === true
                            onToggled: v => Prefs.setValue("compactInterface", v)
                        }
                    }
                }
            }
        }

        // ---- Video window options ---------------------------------------
        GlassCard {
            width: parent.width
            Column {
                width: parent.width
                spacing: 2

                Item {
                    width: parent.width
                    height: 32
                    SettingRow {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "fit"
                        title: "Edge-to-Edge Video"
                        spacing: 6
                        Toggle {
                            checked: Prefs.settings["edgeToEdge"] !== false
                            onToggled: v => Prefs.setValue("edgeToEdge", v)
                        }
                    }
                }
                Item {
                    width: parent.width
                    height: 32
                    SettingRow {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "lock"
                        title: "Lock Window Aspect Ratio"
                        spacing: 6
                        Toggle {
                            checked: Prefs.settings["lockAspectRatio"] === true
                            onToggled: v => Prefs.setValue("lockAspectRatio", v)
                        }
                    }
                }
                Item {
                    width: parent.width
                    height: 38

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        height: 30
                        radius: 8
                        color: fitMouse.pressed ? Theme.rowHover : (fitMouse.containsMouse ? Theme.rowHover : (Theme.dark ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(0, 0, 0, 0.04)))
                        border.width: 1
                        border.color: Theme.separator

                        Row {
                            anchors.centerIn: parent
                            spacing: 7
                            Icon { name: "fit-window"; size: 15; color: Theme.text; anchors.verticalCenter: parent.verticalCenter }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Fit Window to Video"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.Medium
                            }
                        }
                        MouseArea {
                            id: fitMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Ui.fitWindowRequested()
                        }
                    }
                }
            }
        }

        // ---- On Screen Controller position -------------------------------
        SectionLabel { text: "On Screen Controller" }

        Row {
            width: parent.width
            spacing: 8

            Repeater {
                model: [
                    { key: "floating", label: "Floating", icon: "osc-floating" },
                    { key: "top", label: "Top", icon: "osc-top" },
                    { key: "bottom", label: "Bottom", icon: "osc-bottom" }
                ]

                Rectangle {
                    readonly property bool selected: (Prefs.settings["oscPosition"] || "floating") === modelData.key
                    width: (parent.width - 16) / 3
                    height: 68
                    radius: 10
                    color: selected ? (Theme.dark ? Qt.rgba(0.0392, 0.5176, 1, 0.22) : Qt.rgba(0.0392, 0.5176, 1, 0.10)) : (posMouse.containsMouse ? Theme.rowHover : (Theme.dark ? Qt.rgba(1, 1, 1, 0.05) : Qt.rgba(0, 0, 0, 0.035)))
                    border.width: selected ? 1.6 : 1
                    border.color: selected ? Theme.accent : Theme.cardBorder

                    Column {
                        anchors.centerIn: parent
                        spacing: 5
                        Icon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            name: modelData.icon
                            size: 24
                            color: selected ? Theme.text : Theme.text2
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            color: selected ? Theme.text : Theme.text2
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            font.weight: selected ? Font.DemiBold : Font.Normal
                        }
                    }
                    MouseArea {
                        id: posMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Prefs.setValue("oscPosition", modelData.key)
                    }
                }
            }
        }

        // ---- Sidebar positions -------------------------------------------
        SectionLabel { text: "Sidebar Position" }

        GlassCard {
            width: parent.width
            Column {
                width: parent.width
                spacing: 2

                Item {
                    width: parent.width
                    height: 32
                    SettingRow {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "gear"
                        title: "Settings"
                        spacing: 6
                        SidePicker {
                            value: Prefs.settings["settingsSide"] || "right"
                            onPicked: side => Prefs.setValue("settingsSide", side)
                        }
                    }
                }
                Item {
                    width: parent.width
                    height: 32
                    SettingRow {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "playlist"
                        title: "Playlist and Chapters"
                        spacing: 6
                        SidePicker {
                            value: Prefs.settings["playlistSide"] || "left"
                            onPicked: side => Prefs.setValue("playlistSide", side)
                        }
                    }
                }
                Item {
                    width: parent.width
                    height: 34
                    SettingRow {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "plugin"
                        title: "Plugins"
                        spacing: 6
                        SidePicker {
                            value: Prefs.settings["pluginsSide"] || "left"
                            onPicked: side => Prefs.setValue("pluginsSide", side)
                        }
                    }
                }
            }
        }
    }
}
