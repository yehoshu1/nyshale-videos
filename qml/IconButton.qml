import QtQuick

// A small icon-only button with the IINA hover highlight.
Rectangle {
    id: root

    property string iconName: "gear"
    property real iconSize: 18
    property real buttonSize: 32
    property color iconColor: Theme.text
    property color hoverColor: Theme.rowHover
    property bool lit: false
    property bool enabled: true
    property string tip: ""
    property real radiusSize: 8

    signal clicked()

    implicitWidth: buttonSize
    implicitHeight: buttonSize
    width: buttonSize
    height: buttonSize
    radius: radiusSize
    color: mouse.pressed ? Qt.rgba(1, 1, 1, 0.14) : (root.lit ? Theme.accent : (mouse.containsMouse ? hoverColor : "transparent"))
    opacity: enabled ? 1 : 0.4

    Icon {
        anchors.centerIn: parent
        name: root.iconName
        size: root.iconSize
        color: root.lit ? "#ffffff" : root.iconColor
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    // A lightweight tooltip bubble above the button when `tip` is set.
    Rectangle {
        visible: mouse.containsMouse && root.tip.length > 0
        z: 50
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.top
        anchors.bottomMargin: 6
        width: tipText.implicitWidth + 16
        height: tipText.implicitHeight + 8
        radius: 6
        color: Qt.rgba(0.0784, 0.0784, 0.0863, 0.94)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.12)
        Text {
            id: tipText
            anchors.centerIn: parent
            text: root.tip
            color: "#ffffff"
            font.family: Theme.fontFamily
            font.pixelSize: 11
        }
    }
}
