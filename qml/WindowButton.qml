import QtQuick

// A flat title-bar window button (minimise, maximise/restore, close), in
// the style of KDE/GNOME: a subtle glyph that shows a rounded highlight on
// hover; close turns red.
Rectangle {
    id: root

    property string iconName: "win-close"
    property string tip: ""
    property bool danger: false

    signal clicked()

    width: 36
    height: Theme.titlebarHeight
    color: mouse.pressed ? (root.danger ? "#c0392b" : Qt.rgba(1, 1, 1, 0.22))
                         : (mouse.containsMouse ? (root.danger ? "#e0453a" : Qt.rgba(1, 1, 1, 0.13)) : "transparent")

    Icon {
        anchors.centerIn: parent
        name: root.iconName
        size: 15
        color: (mouse.containsMouse && root.danger) ? "#ffffff" : Theme.text
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
