import QtQuick
import QtQuick.Layouts

// A settings row: optional glyph, title (and small subtitle), then whatever
// controls are declared inside it (`trailing` default property), then an
// optional chevron. Place it inside a Column; it fills the column's width.
RowLayout {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool showChevron: false
    property color titleColor: Theme.text
    property real fontSize: 13
    property real rowSpacing: 9
    default property alias trailing: slot.data

    width: parent ? parent.width : implicitWidth
    spacing: rowSpacing

    Icon {
        visible: root.icon.length > 0
        name: root.icon
        size: 16
        color: Theme.text2
        Layout.alignment: Qt.AlignVCenter
        Layout.preferredWidth: visible ? 16 : 0
    }

    ColumnLayout {
        Layout.fillWidth: true
        Layout.alignment: Qt.AlignVCenter
        spacing: 2

        Text {
            Layout.fillWidth: true
            text: root.title
            color: root.titleColor
            font.family: Theme.fontFamily
            font.pixelSize: root.fontSize
            font.weight: Font.Medium
            elide: Text.ElideRight
        }
        Text {
            Layout.fillWidth: true
            visible: root.subtitle.length > 0
            text: root.subtitle
            color: Theme.text2
            font.family: Theme.fontFamily
            font.pixelSize: 11
            wrapMode: Text.Wrap
            lineHeight: 1.15
            maximumLineCount: 3
            elide: Text.ElideRight
        }
    }

    Row {
        id: slot
        Layout.alignment: Qt.AlignVCenter
        spacing: 6
    }

    Icon {
        visible: root.showChevron
        name: "chevron-right"
        size: 14
        color: Theme.text3
        Layout.alignment: Qt.AlignVCenter
    }
}
