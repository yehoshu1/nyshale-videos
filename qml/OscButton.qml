import QtQuick

// A button living on the picture: white glyph, translucent white round (or
// rounded) highlight on hover, optional blue/lit state for toggles.
Rectangle {
    id: root

    property string iconName: "play"
    property real iconSize: 18
    property real buttonSize: 32
    property bool enabled: true
    property bool lit: false
    property string tip: ""
    property color iconColor: "#ffffff"
    property real cornerRadius: buttonSize / 2

    signal clicked()

    width: buttonSize
    height: buttonSize
    radius: cornerRadius
    color: mouse.pressed ? Theme.oscPressed : (mouse.containsMouse ? Theme.oscHover : "transparent")
    opacity: enabled ? (mouse.containsMouse || lit ? 1 : 0.94) : 0.34

    Icon {
        anchors.centerIn: parent
        name: root.iconName
        size: root.iconSize
        color: root.lit ? Theme.accent : root.iconColor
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
