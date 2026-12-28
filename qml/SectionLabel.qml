import QtQuick

// A small centred section heading with hairlines fading out to either side,
// as IINA's Layout and Settings panes use.
Item {
    id: root

    property string text: ""
    width: parent ? parent.width : 200
    height: 22

    Row {
        anchors.fill: parent
        spacing: 10

        Rectangle {
            width: (parent.width - label.implicitWidth - 20) / 2
            height: 1
            anchors.verticalCenter: parent.verticalCenter
            gradient: Gradient {
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 1; color: Theme.divider }
            }
        }
        Text {
            id: label
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: Theme.text2
            font.family: Theme.fontFamily
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }
        Rectangle {
            width: (parent.width - label.implicitWidth - 20) / 2
            height: 1
            anchors.verticalCenter: parent.verticalCenter
            gradient: Gradient {
                GradientStop { position: 0; color: Theme.divider }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }
}
