import QtQuick

// A rounded settings card, as in IINA's sidebars and settings window.
Rectangle {
    id: root

    property bool selected: false
    default property alias content: inner.data

    radius: Theme.radiusLg
    color: Theme.cardBg
    border.width: 1
    border.color: root.selected ? Theme.accent : Theme.cardBorder
    implicitHeight: inner.childrenRect.height + 16

    Item {
        id: inner
        x: 0
        y: 8
        width: parent.width
        height: childrenRect.height
    }
}
