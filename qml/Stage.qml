import QtQuick
import QtQuick.Effects
import QtQuick.Window

// The picture and the On Screen Controller over it. libmpv draws into
// VideoOutput; the controller follows the chosen Layout (floating capsule,
// docked top or docked bottom), hides itself after three idle seconds while
// a video plays, and comes back on pointer movement. Clicks, double clicks,
// wheel and drags follow the preferences set in Control.
Item {
    id: stage

    property var windowRef: null
    // Space taken by floating sidebars on either side, so the floating OSC
    // centres in the part of the picture that is actually visible.
    property real insetLeft: 0
    property real insetRight: 0
    property string errorText: ""
    // Which corners meet the window's rounded corners.
    property real cornerRadius: Ui.fullscreen ? 0 : 12
    property bool roundTopLeft: false
    property bool roundTopRight: false
    property bool roundBottomLeft: !Ui.fullscreen
    property bool roundBottomRight: !Ui.fullscreen
    property bool controlsAllowed: true

    readonly property bool pip: Ui.pip
    readonly property bool fullscreen: Ui.fullscreen

    property bool pointerRecently: true
    property bool pinnedChrome: false
    property bool resumedOpen: false
    property real resumedFrom: -1
    property bool startedOver: false

    readonly property bool chromeShown: Ui.demoMode || pinnedChrome || !Player.playing || pointerRecently
                                        || stage.chromeHovered || Ui.contextMenuOpen || Ui.osdVisible || pip

    property bool chromeHovered: false

    function wake() {
        pointerRecently = true
        idle.restart()
    }

    function toggleChrome() {
        pinnedChrome = !pinnedChrome
        wake()
    }

    function flash(text, icon, value) {
        Ui.osd(text, icon, value)
        wake()
    }

    Timer {
        id: idle
        interval: 3200
        onTriggered: stage.pointerRecently = false
    }

    Connections {
        target: Player
        function onPlayingChanged() {
            stage.wake()
            if (!Player.playing)
                stage.pinnedChrome = false
        }
        function onFileChanged() {
            stage.wake()
            stage.resumedOpen = false
            stage.resumedFrom = -1
            stage.startedOver = false
        }
        function onResumed(position) {
            stage.resumedFrom = position
            stage.startedOver = false
            stage.resumedOpen = true
            Ui.toast(qsTr("Playing from %1, where you left off").arg(Theme.time(position)), qsTr("Start over"), "resume")
        }
        function onNotice(text) {
            Ui.toast(text, "", "notice")
        }
    }

    // ---- The picture ------------------------------------------------------
    Item {
        id: picture
        anchors.fill: parent
        layer.enabled: stage.cornerRadius > 0
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: corners
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
        }

        VideoOutput {
            anchors.fill: parent
        }

        // Legibility gradients behind the controls.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: stage.fullscreen ? 110 : 70
            visible: !stage.pip
            opacity: stage.chromeShown && Prefs.settings["oscPosition"] === "top" ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.motion } }
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.55) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0) }
            }
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: stage.pip ? 70 : 140
            visible: !stage.pip && Prefs.settings["oscPosition"] !== "top"
            opacity: stage.chromeShown && stage.controlsAllowed ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.motion } }
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0) }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.62) }
            }
        }
    }

    Rectangle {
        id: corners
        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true
        topLeftRadius: stage.roundTopLeft ? stage.cornerRadius : 0
        topRightRadius: stage.roundTopRight ? stage.cornerRadius : 0
        bottomLeftRadius: stage.roundBottomLeft ? stage.cornerRadius : 0
        bottomRightRadius: stage.roundBottomRight ? stage.cornerRadius : 0
        color: "#000000"
    }

    // Error text when the file could not be opened.
    Rectangle {
        anchors.centerIn: parent
        visible: stage.errorText.length > 0 && !Player.loaded
        width: Math.min(errorText.implicitWidth + 44, parent.width - 80)
        height: errorText.implicitHeight + 36
        radius: 12
        color: Qt.rgba(0.0784, 0.0784, 0.0863, 0.82)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)
        Row {
            anchors.centerIn: parent
            spacing: 10
            Icon { name: "warning"; size: 20; color: Theme.warning; anchors.verticalCenter: parent.verticalCenter }
            Text {
                id: errorText
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, stage.width - 140)
                text: stage.errorText
                color: "#ffffff"
                font.family: Theme.fontFamily
                font.pixelSize: 14
                wrapMode: Text.Wrap
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    // ---- Picture mouse area: click, double click, wheel, drag ------------
    MouseArea {
        id: surface
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: stage.chromeShown || stage.pip ? Qt.ArrowCursor : Qt.BlankCursor

        property point origin
        property bool dragMoved: false
        property real turned: 0

        onPositionChanged: e => {
            stage.wake()
            if (pressedButtons === Qt.LeftButton && stage.pip && !dragMoved && Math.abs(e.x - origin.x) + Math.abs(e.y - origin.y) > 4) {
                dragMoved = true
                if (stage.windowRef && stage.windowRef.startSystemMove)
                    stage.windowRef.startSystemMove()
            }
        }
        onPressed: e => {
            origin = Qt.point(e.x, e.y)
            dragMoved = false
        }
        onClicked: e => {
            stage.wake()
            if (e.button === Qt.RightButton) {
                if (!stage.pip) {
                    const p = mapToItem(null, e.x, e.y)
                    Ui.contextMenuX = p.x
                    Ui.contextMenuY = p.y
                    Ui.contextMenuOpen = true
                }
            } else if (e.button === Qt.MiddleButton) {
                if (Prefs.settings["singleClick"] !== "none" && !stage.pip)
                    Player.playPause()
            } else if (e.button === Qt.LeftButton && !stage.pip && !dragMoved) {
                clickTimer.restart()
            }
        }
        onDoubleClicked: e => {
            if (e.button !== Qt.LeftButton || stage.pip)
                return
            clickTimer.stop()
            const action = Prefs.settings["doubleClick"] || "fullscreen"
            if (action === "fullscreen")
                Ui.toggleFullscreen()
            else if (action === "playPause")
                Player.playPause()
        }
        onWheel: e => {
            const steps = Math.trunc((turned + e.angleDelta.y) / 120)
            if (steps === 0) {
                turned += e.angleDelta.y
                return
            }
            turned = (turned + e.angleDelta.y) - steps * 120
            stage.wake()
            const action = Prefs.settings["scrollAction"] || "volume"
            if (action === "volume") {
                Player.adjustVolume(steps * Math.round(Prefs.settings["volumeStep"] || 5))
                stage.flash("Volume " + Player.volume + "%", Player.volume === 0 || Player.muted ? "volume-mute" : "volume", Player.volume / 100)
            } else if (action === "seek") {
                const delta = steps * (Prefs.settings["wheelSeekStep"] || 5)
                Player.skip(delta)
                stage.flash((delta > 0 ? "+" : "") + delta + "s", "speed", -1)
            }
        }

        Timer {
            id: clickTimer
            interval: 230
            onTriggered: {
                const action = Prefs.settings["singleClick"] || "playPause"
                if (action === "playPause")
                    Player.playPause()
                else if (action === "toggleControls")
                    stage.toggleChrome()
            }
        }
    }

    // ---- On Screen Controller --------------------------------------------
    // Floating capsule, docked top or docked bottom, as chosen in Layout.
    readonly property string oscPosition: Prefs.settings["oscPosition"] || "floating"
    readonly property bool oscActive: Player.loaded && stage.controlsAllowed && !Ui.musicMode && !Ui.miniMode
    readonly property bool compactOsc: Prefs.settings["compactInterface"] === true
    readonly property bool oscFloatingVisible: oscFloating.visible
    readonly property bool oscTopVisible: oscTop.visible
    readonly property bool oscBottomVisible: oscBottom.visible

    OscFloating {
        id: oscFloating
        visible: stage.oscActive && stage.oscPosition === "floating" && stage.chromeShown
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.motion } }
        pip: stage.pip
        preferredWidth: stage.pip ? 330 : (stage.compactOsc ? 420 : 480)
        x: stage.insetLeft + (stage.width - stage.insetLeft - stage.insetRight - width) / 2
        y: stage.height - height - (stage.pip ? 8 : (stage.compactOsc ? 20 : 28))
        onHoveredChanged: stage.updateChromeHover()
    }

    OscTop {
        id: oscTop
        visible: stage.oscActive && stage.oscPosition === "top" && stage.chromeShown
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.motion } }
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        width: parent.width
        onHoveredChanged: stage.updateChromeHover()
    }

    OscBottom {
        id: oscBottom
        visible: stage.oscActive && stage.oscPosition === "bottom" && stage.chromeShown
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.motion } }
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: parent.width
        onHoveredChanged: stage.updateChromeHover()
    }

    function updateChromeHover() {
        stage.chromeHovered = oscFloating.hovered || oscTop.hovered || oscBottom.hovered
        if (stage.chromeHovered)
            wake()
    }

    onWidthChanged: updateChromeHover()
    onHeightChanged: updateChromeHover()

    // Back to the window from picture in picture.
    IconButton {
        visible: stage.pip && stage.chromeShown
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        iconName: "fullscreen"
        iconSize: 15
        buttonSize: 28
        iconColor: "#ffffff"
        hoverColor: Qt.rgba(1, 1, 1, 0.18)
        tip: "Back to the window"
        onClicked: Ui.togglePip()
    }

    // Pinned controls hint (single click set to toggleControls).
    Text {
        visible: stage.pinnedChrome && !stage.pip
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 14
        text: Player.title
        color: Qt.rgba(1, 1, 1, 0.85)
        font.family: Theme.fontFamily
        font.pixelSize: 12
        font.weight: Font.DemiBold
        style: Text.Raised
        styleColor: Qt.rgba(0, 0, 0, 0.35)
    }

    // ---- On Screen Display (volume, speed, seek, ...) ---------------------
    Rectangle {
        id: osdBox
        visible: Ui.osdVisible
        opacity: visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.motionFast } }
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: stage.fullscreen ? 64 : 26
        width: Math.max(150, Math.max(osdRow.implicitWidth, 150) + 34)
        height: Ui.osdValue >= 0 ? 66 : 46
        radius: 14
        // Liquid Glass (translucent, with a bright edge) or a solid pill.
        color: Prefs.settings["liquidOsd"] !== false ? Qt.rgba(0.0941, 0.0941, 0.1059, 0.80) : "#1c1c1e"
        border.width: Prefs.settings["liquidOsd"] !== false ? 1 : 0
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Column {
            anchors.centerIn: parent
            spacing: 7
            Row {
                id: osdRow
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Icon {
                    visible: Ui.osdIcon.length > 0
                    name: Ui.osdIcon
                    size: 17
                    color: "#ffffff"
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Ui.osdText
                    color: "#ffffff"
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                }
            }
            Rectangle {
                visible: Ui.osdValue >= 0
                anchors.horizontalCenter: parent.horizontalCenter
                width: 140
                height: 4
                radius: 2
                color: Qt.rgba(1, 1, 1, 0.24)
                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, Ui.osdValue))
                    height: parent.height
                    radius: 2
                    color: "#ffffff"
                }
            }
        }
    }

    // ---- Toast (resume offer, notices) -----------------------------------
    Rectangle {
        id: toast
        visible: Ui.toastVisible && Ui.toastText.length > 0
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: stage.controlsAllowed ? (stage.pip ? 76 : (Prefs.settings["oscPosition"] === "bottom" ? 78 : 118)) : 28
        width: toastRow.implicitWidth + 32
        height: 42
        radius: 21
        color: Qt.rgba(0.102, 0.102, 0.1137, 0.92)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.14)

        Row {
            id: toastRow
            anchors.centerIn: parent
            spacing: 12
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Ui.toastText
                color: "#ffffff"
                font.family: Theme.fontFamily
                font.pixelSize: 13
                elide: Text.ElideRight
                width: Math.min(implicitWidth, Math.max(160, stage.width - 240))
            }
            Rectangle {
                visible: Ui.toastAction.length > 0
                anchors.verticalCenter: parent.verticalCenter
                width: actionLabel.implicitWidth + 20
                height: 26
                radius: 13
                color: actionMouse.pressed ? "#0064d2" : (actionMouse.containsMouse ? Theme.accentHover : Theme.accent)
                Text {
                    id: actionLabel
                    anchors.centerIn: parent
                    text: Ui.toastAction
                    color: "#ffffff"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: actionMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (Ui.toastActionKind === "resume" && stage.resumedFrom >= 0) {
                            if (!stage.startedOver) {
                                Player.seek(0)
                                stage.startedOver = true
                                Ui.toast(qsTr("Playing from the start"), qsTr("Back to %1").arg(Theme.time(stage.resumedFrom)), "resume")
                            } else {
                                Player.seek(stage.resumedFrom)
                                stage.startedOver = false
                                Ui.hideToast()
                            }
                        } else {
                            Ui.hideToast()
                        }
                    }
                }
            }
        }
    }

    onChromeShownChanged: if (!chromeShown) pinnedChrome = false
}
