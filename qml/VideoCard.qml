import QtQuick

// A library card: 16:9 cover from Thumbnails (made locally by a headless
// libmpv), duration badge, watch-progress bar, title and file name.
Item {
    id: root

    property string path: ""
    property string title: ""
    property string subtitle: ""
    property real progress: 0
    property bool watched: false
    property bool big: false

    signal activated()
    signal removeRequested()

    readonly property var info: thumbInfo

    implicitWidth: big ? 236 : 208
    implicitHeight: width * 9 / 16 + 46

    property var thumbInfo: ({})
    property bool hovered: false
    readonly property bool thumbsEnabled: Prefs.settings["pluginThumbnails"] !== false

    function refresh() {
        if (root.path.length > 0 && root.thumbsEnabled)
            thumbInfo = Thumbnails.info(root.path)
        else
            thumbInfo = ({})
    }
    onThumbsEnabledChanged: refresh()

    Component.onCompleted: refresh()
    onPathChanged: refresh()

    Connections {
        target: Thumbnails
        function onReady(path, info) {
            if (path === root.path)
                root.thumbInfo = info
        }
    }

    Rectangle {
        id: cover
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: root.width * 9 / 16
        radius: 10
        color: Theme.cardBg
        border.width: 1
        border.color: root.hovered ? Theme.accent : Theme.cardBorder
        clip: true

        // Placeholder gradient while a thumbnail is being made.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.dark ? "#2b3448" : "#dbe4f5" }
                GradientStop { position: 1; color: Theme.dark ? "#1a1d26" : "#eef1f7" }
            }
            Icon {
                anchors.centerIn: parent
                name: "movie"
                size: 30
                color: Theme.text3
            }
        }

        Image {
            anchors.fill: parent
            visible: status === Image.Ready
            source: root.thumbInfo && root.thumbInfo.image ? root.thumbInfo.image : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            sourceSize.width: 520
            sourceSize.height: 292
        }

        // A play glyph on hover.
        Rectangle {
            visible: root.hovered
            anchors.centerIn: parent
            width: 40
            height: 40
            radius: 20
            color: Qt.rgba(0, 0, 0, 0.55)
            Icon { anchors.centerIn: parent; name: "play"; size: 20; color: "#ffffff" }
        }

        // Duration badge.
        Rectangle {
            visible: root.thumbInfo && root.thumbInfo.duration > 0
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 6
            height: 18
            width: durText.implicitWidth + 10
            radius: 5
            color: Qt.rgba(0, 0, 0, 0.72)
            Text {
                id: durText
                anchors.centerIn: parent
                text: Theme.time(root.thumbInfo.duration || 0)
                color: "#ffffff"
                font.family: Theme.fontFamily
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }
        }

        // Watch progress along the bottom of the cover.
        Rectangle {
            visible: root.progress > 0
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 3
            color: Qt.rgba(0, 0, 0, 0.35)
            Rectangle {
                width: parent.width * Math.max(0, Math.min(1, root.progress))
                height: parent.height
                color: root.watched ? Theme.success : Theme.accent
            }
        }

        // Status dot for watched.
        Rectangle {
            visible: root.watched
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.margins: 6
            height: 18
            width: watchedRow.implicitWidth + 10
            radius: 5
            color: Qt.rgba(0, 0, 0, 0.66)
            Row {
                id: watchedRow
                anchors.centerIn: parent
                spacing: 3
                Icon { name: "check"; size: 10; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
                Text { anchors.verticalCenter: parent.verticalCenter; text: "Watched"; color: "#ffffff"; font.family: Theme.fontFamily; font.pixelSize: 10; font.weight: Font.DemiBold }
            }
        }
    }

    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: cover.bottom
        anchors.topMargin: 7
        spacing: 2

        Text {
            width: parent.width
            text: root.title
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
            elide: Text.ElideMiddle
        }
        Text {
            width: parent.width
            text: root.subtitle
            color: Theme.text2
            font.family: Theme.fontFamily
            font.pixelSize: 10
            elide: Text.ElideMiddle
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.bottomMargin: 40
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onEntered: root.hovered = true
        onExited: root.hovered = false
        onClicked: e => {
            if (e.button === Qt.LeftButton)
                root.activated()
            else
                root.removeRequested()
        }
    }
}
