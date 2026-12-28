import QtQuick
import QtQuick.Window

// The window's title bar, in the style of the desktop rather than macOS:
// the file's icon and name at the left, the sidebar toggles, and the
// minimise / maximise / close buttons at the right. Dragging moves the
// window; double-clicking zooms it.
Rectangle {
    id: root

    property var windowRef: null
    property string title: Player.path.length > 0 ? Player.fileName : "Nyshale Videos"
    property bool watching: Player.path.length > 0
    property bool showToggles: true
    property bool showSidebarToggle: true
    property bool sidebarOpen: Ui.rightOpen
    property bool showInspectorToggle: true
    property bool inspectorOpen: Ui.inspectorOpen
    property bool showPlaylistToggle: true
    property bool playlistOpen: Ui.leftOpen
    property bool dockedInspector: false
    property bool roundTopLeft: true
    property bool roundTopRight: true
    readonly property real cornerRadius: 12

    color: Theme.titlebar
    height: Theme.titlebarHeight
    topLeftRadius: roundTopLeft ? cornerRadius : 0
    topRightRadius: roundTopRight ? cornerRadius : 0

    // Drag area under the bar's content: moves the window.
    MouseArea {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 220
        acceptedButtons: Qt.LeftButton
        onPressed: mouse => {
            if (root.windowRef && root.windowRef.startSystemMove)
                root.windowRef.startSystemMove()
        }
        onDoubleClicked: {
            if (root.windowRef) {
                if (root.windowRef.visibility === Window.Maximized)
                    root.windowRef.showNormal()
                else
                    root.windowRef.showMaximized()
            }
        }
    }

    // File glyph + name.
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.right: rightGroup.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 7

        Image {
            visible: !root.watching
            width: 16
            height: 16
            source: "qrc:/qt/qml/Nyshale/Videos/data/nyshale-logo.png"
            sourceSize.width: 32
            sourceSize.height: 32
            fillMode: Image.PreserveAspectFit
            smooth: true
            anchors.verticalCenter: parent.verticalCenter
        }
        Icon {
            visible: root.watching
            name: "movie"
            size: 16
            color: Theme.text
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, parent.width - 24)
            text: root.title
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
            elide: Text.ElideMiddle
        }
    }

    // Sidebar toggles, then the window buttons.
    Row {
        id: rightGroup
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Row {
            id: rightTools
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            visible: root.showToggles

            IconButton {
                visible: root.showPlaylistToggle && root.watching
                iconName: "playlist"
                iconSize: 16
                buttonSize: 28
                tip: "Playlist and Chapters (B)"
                lit: root.playlistOpen
                iconColor: Theme.text2
                hoverColor: Qt.rgba(1, 1, 1, 0.10)
                onClicked: Ui.toggleLeft("playlist")
            }
            IconButton {
                visible: root.showInspectorToggle && root.watching
                iconName: "tune"
                iconSize: 16
                buttonSize: 28
                tip: "Inspector (I)"
                lit: root.inspectorOpen
                iconColor: Theme.text2
                hoverColor: Qt.rgba(1, 1, 1, 0.10)
                onClicked: Ui.toggleInspector()
            }
            IconButton {
                visible: root.showSidebarToggle && root.watching
                iconName: root.sidebarOpen ? "sidebar-right" : "panel"
                iconSize: 17
                buttonSize: 28
                tip: "Settings sidebar (S)"
                lit: false
                iconColor: root.sidebarOpen ? Theme.accent : Theme.text2
                hoverColor: Qt.rgba(1, 1, 1, 0.10)
                onClicked: Ui.toggleRight()
            }
        }

        Item { width: 8; height: 1 }

        // Window controls: minimise, maximise / restore, close.
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 0

            WindowButton {
                iconName: "win-minimize"
                tip: "Minimise"
                onClicked: if (root.windowRef) root.windowRef.showMinimized()
            }
            WindowButton {
                iconName: root.windowRef && root.windowRef.visibility === Window.Maximized ? "win-restore" : "win-maximize"
                tip: root.windowRef && root.windowRef.visibility === Window.Maximized ? "Restore" : "Maximise"
                onClicked: {
                    if (!root.windowRef)
                        return
                    if (root.windowRef.visibility === Window.Maximized)
                        root.windowRef.showNormal()
                    else
                        root.windowRef.showMaximized()
                }
            }
            WindowButton {
                iconName: "win-close"
                tip: "Close"
                danger: true
                onClicked: if (root.windowRef) root.windowRef.close()
            }
        }
    }
}
