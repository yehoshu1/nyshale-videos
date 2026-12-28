import QtQuick

// A large icon button for Music Mode.
Rectangle {
    id: root

    property string iconName: "play"
    property real iconSize: 20
    property real buttonSize: 36
    property bool enabled: true
    property bool lit: false
    property string tip: ""

    signal clicked()

    width: buttonSize
    height: buttonSize
    radius: buttonSize / 2
    color: mouse.pressed ? Qt.rgba(1, 1, 1, 0.16) : (mouse.containsMouse ? (Theme.dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)) : "transparent")
    opacity: enabled ? 1 : 0.32

    Icon {
        anchors.centerIn: parent
        name: root.iconName
        size: root.iconSize
        color: root.lit ? Theme.accent : Theme.text
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Rectangle {
        visible: mouse.containsMouse && root.tip.length > 0
        z: 60
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.top
        anchors.bottomMargin: 6
        width: tipLabel.implicitWidth + 16
        height: tipLabel.implicitHeight + 8
        radius: 6
        color: Qt.rgba(0.0706, 0.0706, 0.0784, 0.94)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
        Text {
            id: tipLabel
            anchors.centerIn: parent
            text: root.tip
            color: "#ffffff"
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }
    }
}
