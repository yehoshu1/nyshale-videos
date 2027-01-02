import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

// The keyboard shortcut cheat sheet (IINA's Help › Key Bindings): every
// watching shortcut on one card, also reachable with "?".
Rectangle {
    id: root

    visible: Ui.shortcutsOpen
    anchors.fill: parent
    z: 94
    color: Theme.scrim

    readonly property var groups: [
        { title: "Playback", items: [
            { keys: ["Space"], action: "Play or pause" },
            { keys: ["←", "→"], action: "Seek back / forward 5 s" },
            { keys: ["⌥←", "⌥→"], action: "Previous / next frame" },
            { keys: ["⇧←", "⇧→"], action: "Previous / next subtitle" },
            { keys: ["[", "]"], action: "Slow down / speed up" },
            { keys: ["\\"], action: "Normal speed" },
            { keys: ["L"], action: "Loop current file" },
            { keys: ["⇧L"], action: "Loop playlist" },
            { keys: ["N", "P"], action: "Next / previous video" }
        ] },
        { title: "Sound and picture", items: [
            { keys: ["↑", "↓"], action: "Volume ±5%" },
            { keys: ["⌥↑", "⌥↓"], action: "Volume ±1%" },
            { keys: ["M"], action: "Mute / unmute" },
            { keys: ["C"], action: "Cycle subtitles" },
            { keys: ["A"], action: "Cycle audio track" },
            { keys: ["F", "F11"], action: "Full screen" },
            { keys: ["Ctrl+P"], action: "Picture in picture" },
            { keys: ["Ctrl+S"], action: "Screenshot" },
            { keys: ["T"], action: "Music Mode" }
        ] },
        { title: "Panels and files", items: [
            { keys: ["S"], action: "Settings sidebar" },
            { keys: ["B"], action: "Playlist and Chapters" },
            { keys: ["I"], action: "Inspector" },
            { keys: ["G"], action: "Search subtitles online" },
            { keys: ["Ctrl+O"], action: "Open file" },
            { keys: ["Ctrl+Shift+O"], action: "Open URL" },
            { keys: ["Ctrl+,"], action: "Settings" },
            { keys: ["?"], action: "This cheat sheet" },
            { keys: ["Esc"], action: "Close / leave full screen / back" }
        ] }
    ]

    MouseArea {
        anchors.fill: parent
        onClicked: Ui.shortcutsOpen = false
    }

    Rectangle {
        id: sheet
        anchors.centerIn: parent
        width: Math.min(860, parent.width - 60)
        height: Math.min(600, parent.height - 56)
        radius: 14
        color: Theme.paneBg
        border.width: 1
        border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)
        clip: true

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Item {
            id: header
            x: 22
            y: 16
            width: parent.width - 44
            height: 34
            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10
                Rectangle {
                    width: 32
                    height: 32
                    radius: 8
                    color: Theme.accentSoft
                    Icon { anchors.centerIn: parent; name: "keyboard"; size: 18; color: Theme.accent }
                }
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0
                    Text { text: "Keyboard Shortcuts"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 16; font.weight: Font.Bold }
                    Text { text: "IINA-style defaults for desktop"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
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
                onClicked: Ui.shortcutsOpen = false
            }
        }

        ScrollView {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: header.bottom
            anchors.bottom: parent.bottom
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.topMargin: 14
            anchors.bottomMargin: 16
            contentWidth: availableWidth
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            Column {
                width: parent.width
                spacing: 14

                Repeater {
                    model: root.groups
                    GlassCard {
                        width: parent.width
                        Column {
                            x: 16
                            width: parent.width - 32
                            spacing: 0
                            Text {
                                text: modelData.title
                                color: Theme.text2
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                font.letterSpacing: 0.7
                                height: 28
                                verticalAlignment: Text.AlignVCenter
                            }
                            Repeater {
                                model: modelData.items
                                Item {
                                    width: parent.width
                                    height: 34
                                    Rectangle { visible: index > 0; anchors.top: parent.top; width: parent.width; height: 1; color: Theme.separator }
                                    RowLayout {
                                        anchors.fill: parent
                                        spacing: 8
                                        Row {
                                            Layout.preferredWidth: 170
                                            spacing: 5
                                            Repeater {
                                                model: modelData.keys
                                                Rectangle {
                                                    height: 22
                                                    width: Math.max(26, kl.implicitWidth + 12)
                                                    radius: 6
                                                    color: Theme.chipBg
                                                    border.width: 1
                                                    border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.10)
                                                    Text { id: kl; anchors.centerIn: parent; text: modelData; color: Theme.text; font.family: Theme.monoFamily; font.pixelSize: 10; font.weight: Font.DemiBold }
                                                }
                                            }
                                        }
                                        Text { Layout.fillWidth: true; text: modelData.action; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 13; elide: Text.ElideRight }
                                    }
                                }
                            }
                            Item { width: 1; height: 8 }
                        }
                    }
                }
                Item { width: 1; height: 4 }
            }
        }
    }
}
