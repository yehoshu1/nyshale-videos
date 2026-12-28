import QtQuick

// An iOS/macOS-style switch. The parent owns the state (`checked`) and
// updates it in onToggled, so bindings stay alive.
Item {
    id: root

    property bool checked: false
    property bool enabled: true
    property real widthOverride: 42

    signal toggled(bool checked)

    implicitWidth: widthOverride
    implicitHeight: 24

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.accent : Theme.toggleOff
        opacity: root.enabled ? 1 : 0.45
        Behavior on color { ColorAnimation { duration: Theme.motionFast } }
    }

    Rectangle {
        width: 20
        height: 20
        radius: 10
        y: 2
        x: root.checked ? root.width - 22 : 2
        color: "#ffffff"
        opacity: root.enabled ? 1 : 0.8
        border.width: 1
        border.color: Qt.rgba(0, 0, 0, 0.06)
        Behavior on x {
            NumberAnimation { duration: Theme.motionFast; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        cursorShape: Qt.PointingHandCursor
        enabled: root.enabled
        onClicked: root.toggled(!root.checked)
    }
}
