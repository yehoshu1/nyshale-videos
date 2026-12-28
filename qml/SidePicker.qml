import QtQuick

// A left/right position picker, as in the Layout sidebar's Sidebar Position
// rows: a pair of small sidebar glyphs with the chosen side in IINA blue.
Item {
    id: root

    property string value: "left" // "left" | "right"
    property bool enabled: true

    signal picked(string side)

    implicitWidth: 66
    implicitHeight: 28

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Theme.segmentedBg
        border.width: 1
        border.color: Theme.separator
    }

    Row {
        anchors.fill: parent
        anchors.margins: 2
        spacing: 2

        Repeater {
            model: ["left", "right"]

            Rectangle {
                width: (root.width - 6) / 2
                height: parent.height
                radius: 6
                color: root.value === modelData ? Theme.accent : (sideMouse.containsMouse ? Theme.separator : "transparent")
                opacity: root.enabled ? 1 : 0.5
                Icon {
                    anchors.centerIn: parent
                    name: modelData === "left" ? "sidebar-left" : "sidebar-right"
                    size: 16
                    color: root.value === modelData ? "#ffffff" : Theme.text2
                }
                MouseArea {
                    id: sideMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.enabled) root.picked(modelData)
                }
            }
        }
    }
}
