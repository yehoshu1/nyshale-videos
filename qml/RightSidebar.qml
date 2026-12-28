import QtQuick

// The right-hand sidebar from IINA 1.5: a Liquid Glass panel with a round
// back button and a pill of icon tabs (Layout, Video, Audio, Subtitles).
// Its panes are separate files; the tab lives in Ui.rightTab.
Rectangle {
    id: root

    property bool floating: true
    // Docked on the left half of the window (rounded on its left corners).
    property bool cornerLeft: false
    property real panelWidth: 352
    property alias hovered: sideHover.hovered
    readonly property string tab: Ui.rightTab
    readonly property bool liquid: Prefs.settings["liquidSidebar"] !== false

    width: panelWidth
    radius: floating ? 18 : 0
    topLeftRadius: floating ? radius : (cornerLeft ? 12 : 0)
    bottomLeftRadius: floating ? radius : (cornerLeft ? 12 : 0)
    topRightRadius: floating ? radius : (cornerLeft ? 0 : 12)
    bottomRightRadius: floating ? radius : (cornerLeft ? 0 : 12)
    color: floating ? (liquid ? Theme.glassStrong : (Theme.dark ? "#242427" : "#f1f1f4")) : Theme.sidebarBg
    border.width: floating ? 1 : 0
    border.color: Theme.glassBorder
    clip: true

    HoverHandler { id: sideHover }

    // Glass sheen across the top.
    Rectangle {
        visible: root.floating && root.liquid
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: 90
        radius: root.radius
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.glassSheen }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    // ---- Header: back button + tab pill --------------------------------
    Item {
        id: header
        x: 14
        y: 12
        width: parent.width - 28
        height: 40

        Rectangle {
            id: backButton
            width: 34
            height: 34
            radius: 17
            anchors.verticalCenter: parent.verticalCenter
            color: backMouse.pressed ? Theme.oscPressed : (backMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.16) : (Theme.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.05)))
            border.width: Theme.dark ? 0 : 1
            border.color: Theme.glassBorder

            Icon {
                anchors.centerIn: parent
                name: "chevron-left"
                size: 18
                color: Theme.text
            }
            MouseArea {
                id: backMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Ui.toggleRight()
            }
        }

        // The pill: one icon per tab; the chosen tab shows its label too.
        Rectangle {
            id: pill
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: 34
            width: tabsRow.implicitWidth + 8
            radius: 17
            color: Theme.dark ? Qt.rgba(0.1176, 0.1176, 0.1294, 0.62) : Qt.rgba(0, 0, 0, 0.06)
            border.width: 1
            border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)

            Row {
                id: tabsRow
                anchors.centerIn: parent
                spacing: 2

                Repeater {
                    model: [
                        { key: "layout", label: "Layout", icon: "layout-lines" },
                        { key: "video", label: "Video", icon: "landscape" },
                        { key: "audio", label: "Audio", icon: "audio" },
                        { key: "subtitles", label: "Subtitles", icon: "subtitles" }
                    ]

                    Rectangle {
                        readonly property bool selected: root.tab === modelData.key
                        width: tabContent.implicitWidth + 18
                        height: 28
                        radius: 14
                        anchors.verticalCenter: parent.verticalCenter
                        color: selected ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.85)) : (tabMouse.containsMouse ? Qt.rgba(1, 1, 1, 0.08) : "transparent")
                        border.width: selected && !Theme.dark ? 1 : 0
                        border.color: Qt.rgba(0, 0, 0, 0.06)
                        Behavior on color { ColorAnimation { duration: Theme.motionFast } }

                        Row {
                            id: tabContent
                            anchors.centerIn: parent
                            spacing: 5
                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                name: modelData.icon
                                size: 15
                                color: selected ? Theme.text : Theme.text2
                            }
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: selected
                                text: modelData.label
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                            }
                        }
                        MouseArea {
                            id: tabMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Ui.rightTab = modelData.key
                        }
                    }
                }
            }
        }
    }

    // ---- Panes -----------------------------------------------------------
    Item {
        id: paneHost
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: header.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: 8
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        anchors.bottomMargin: 10

        Loader {
            anchors.fill: parent
            sourceComponent: root.tab === "video" ? videoPane : root.tab === "audio" ? audioPane : root.tab === "subtitles" ? subtitlesPane : layoutPane
        }

        Component { id: layoutPane; LayoutPane { anchors.fill: parent } }
        Component { id: videoPane; VideoPane { anchors.fill: parent } }
        Component { id: audioPane; AudioPane { anchors.fill: parent } }
        Component { id: subtitlesPane; SubtitlesPane { anchors.fill: parent } }
    }
}
