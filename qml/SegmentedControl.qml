import QtQuick

// A macOS-style segmented control: a dark rounded trough with the chosen
// segment in IINA blue. Options are strings or { label, icon }.
Item {
    id: root

    property var options: []
    property int currentIndex: 0
    property bool enabled: true
    property real fontSize: 13
    property bool fill: true
    property real segmentHeight: 26

    signal activated(int index)

    implicitWidth: fill ? 200 : row.implicitWidth + 4
    implicitHeight: segmentHeight + 4

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: Theme.segmentedBg
        border.width: 1
        border.color: Theme.separator
    }

    Row {
        id: row
        anchors.fill: parent
        anchors.margins: 2
        spacing: 2

        Repeater {
            model: root.options

            Item {
                id: seg
                readonly property bool selected: index === root.currentIndex
                readonly property var opt: modelData
                readonly property string labelText: typeof opt === "string" ? opt : (opt.label || "")
                readonly property string iconName: typeof opt === "object" && opt.icon ? opt.icon : ""

                width: root.fill ? Math.max(1, (row.width - row.spacing * (root.options.length - 1)) / Math.max(1, root.options.length)) : content.implicitWidth + 22
                height: row.height

                Rectangle {
                    anchors.fill: parent
                    radius: 6
                    color: seg.selected ? (root.enabled ? Theme.accent : Theme.text3) : (segHover.hovered ? Theme.separator : "transparent")
                    Behavior on color { ColorAnimation { duration: Theme.motionFast } }
                }

                Row {
                    id: content
                    anchors.centerIn: parent
                    spacing: 5
                    visible: seg.iconName.length > 0 && seg.labelText.length > 0
                    Icon { visible: seg.iconName.length > 0; name: seg.iconName; size: 14; color: seg.selected ? "#ffffff" : Theme.text2; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: seg.labelText.length > 0
                        text: seg.labelText
                        color: seg.selected ? "#ffffff" : Theme.text2
                        font.family: Theme.fontFamily
                        font.pixelSize: root.fontSize
                        font.weight: seg.selected ? Font.DemiBold : Font.Normal
                    }
                }
                // Icon-only or label-only segments, centred when the Row above is hidden.
                Icon {
                    anchors.centerIn: parent
                    visible: seg.labelText.length === 0 && seg.iconName.length > 0
                    name: seg.iconName
                    size: 15
                    color: seg.selected ? "#ffffff" : Theme.text2
                }
                Text {
                    anchors.centerIn: parent
                    visible: seg.iconName.length === 0
                    text: seg.labelText
                    color: seg.selected ? "#ffffff" : Theme.text2
                    font.family: Theme.fontFamily
                    font.pixelSize: root.fontSize
                    font.weight: seg.selected ? Font.DemiBold : Font.Normal
                    elide: Text.ElideRight
                    width: Math.min(implicitWidth, seg.width - 8)
                    horizontalAlignment: Text.AlignHCenter
                }

                HoverHandler { id: segHover; enabled: root.enabled }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (root.enabled) root.activated(index)
                }
            }
        }
    }
}
