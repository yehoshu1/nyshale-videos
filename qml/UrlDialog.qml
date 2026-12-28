import QtQuick
import QtQuick.Layouts

// Open URL sheet: paste a direct media link (http, https, HLS, RTSP, RTMP,
// FTP, MMS) and play it with libmpv/FFmpeg, as IINA's Open URL does.
Rectangle {
    id: root

    visible: Ui.urlDialogOpen
    anchors.fill: parent
    z: 92
    color: Theme.scrim

    property string urlText: ""

    function submit() {
        const url = urlText.trim()
        if (url.length === 0)
            return
        Ui.urlDialogOpen = false
        Ui.urlOpenRequested(url)
    }

    onVisibleChanged: {
        if (visible) {
            if (Ui.demoMode && urlText.length === 0)
                urlText = "https://download.blender.org/peach/bigbuckbunny_movies/BigBuckBunny_320x180.mp4"
            urlField.forceActiveFocus()
        } else {
            urlField.focus = false
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: Ui.urlDialogOpen = false
    }

    Rectangle {
        id: sheet
        anchors.centerIn: parent
        width: Math.min(560, parent.width - 60)
        height: content.implicitHeight + 44
        radius: 14
        color: Theme.paneBg
        border.width: 1
        border.color: Theme.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)

        MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

        Column {
            id: content
            x: 22
            y: 20
            width: parent.width - 44
            spacing: 12

            RowLayout {
                width: parent.width
                spacing: 10
                Rectangle {
                    width: 34
                    height: 34
                    radius: 9
                    color: Theme.accentSoft
                    Icon { anchors.centerIn: parent; name: "globe"; size: 18; color: Theme.accent }
                }
                Column {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { text: "Open URL"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 16; font.weight: Font.Bold }
                    Text { text: "Stream a direct link with libmpv / FFmpeg"; color: Theme.text2; font.family: Theme.fontFamily; font.pixelSize: 12 }
                }
                IconButton {
                    iconName: "close"
                    iconSize: 15
                    buttonSize: 28
                    iconColor: Theme.text2
                    hoverColor: Theme.rowHover
                    onClicked: Ui.urlDialogOpen = false
                }
            }

            Rectangle {
                width: parent.width
                height: 38
                radius: 9
                color: Theme.fieldBg
                border.width: 1
                border.color: urlField.activeFocus ? Theme.accent : Theme.fieldBorder

                Icon { x: 11; anchors.verticalCenter: parent.verticalCenter; name: "globe"; size: 15; color: Theme.text2 }
                TextInput {
                    id: urlField
                    anchors.left: parent.left
                    anchors.leftMargin: 34
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.urlText
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: 13
                    selectByMouse: true
                    clip: true
                    onTextEdited: root.urlText = text
                    onAccepted: root.submit()
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: urlField.text.length === 0
                        text: "https://example.com/video.mp4"
                        color: Theme.text3
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                    }
                    Keys.onEscapePressed: Ui.urlDialogOpen = false
                }
            }

            Text {
                width: parent.width
                text: "Supported: http, https, HLS (m3u8), rtsp, rtmp, rtmps, mms, ftp, sftp and local file links. Site-specific extraction (yt-dlp) is deliberately off."
                color: Theme.text2
                font.family: Theme.fontFamily
                font.pixelSize: 12
                wrapMode: Text.Wrap
                lineHeight: 1.2
            }

            Row {
                anchors.right: parent.right
                spacing: 8

                Rectangle {
                    height: 32
                    width: cancelLabel.implicitWidth + 26
                    radius: 8
                    color: cancelMouse.containsMouse ? Theme.rowHover : (Theme.dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(0, 0, 0, 0.05))
                    border.width: 1
                    border.color: Theme.separator
                    Text { id: cancelLabel; anchors.centerIn: parent; text: "Cancel"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.Medium }
                    MouseArea {
                        id: cancelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Ui.urlDialogOpen = false
                    }
                }
                Rectangle {
                    height: 32
                    width: openLabel.implicitWidth + 32
                    radius: 8
                    color: root.urlText.trim().length === 0 ? Theme.text3 : (openMouse.pressed ? "#0064d2" : (openMouse.containsMouse ? Theme.accentHover : Theme.accent))
                    Row {
                        anchors.centerIn: parent
                        spacing: 6
                        Icon { name: "play"; size: 13; color: "#ffffff"; anchors.verticalCenter: parent.verticalCenter }
                        Text { id: openLabel; anchors.verticalCenter: parent.verticalCenter; text: "Open URL"; color: "#ffffff"; font.family: Theme.fontFamily; font.pixelSize: 12; font.weight: Font.DemiBold }
                    }
                    MouseArea {
                        id: openMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: root.urlText.trim().length > 0
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.submit()
                    }
                }
            }
        }
    }
}
