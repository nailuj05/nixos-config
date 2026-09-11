import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.ui

// Now-playing, laid out as a column: large cover, then track text, then
// transport. No card chrome, so it can be dropped into another panel.
// Collapses to nothing when no player is running.
Column {
    id: root

    property int coverSize: 150

    spacing: 10
    visible: Media.active
    height: visible ? implicitHeight : 0

    // MPRIS position only notifies on seek/track change, so between those
    // it is estimated locally and resynced whenever the player reports in.
    property real estimatedPosition: 0
    property real lastRaw: -1

    readonly property real length: Media.player && Media.player.lengthSupported
        ? Media.player.length
        : 0

    function resync() {
        root.estimatedPosition = Media.player && Media.player.positionSupported
            ? Media.player.position
            : 0;
    }

    function fmt(seconds) {
        if (!seconds || seconds < 0)
            return "0:00";
        const m = Math.floor(seconds / 60);
        const s = Math.floor(seconds % 60);
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    Component.onCompleted: root.resync()

    Connections {
        target: Media.player
        ignoreUnknownSignals: true
        function onTrackChanged() { root.resync(); }
        function onPositionChanged() { root.resync(); }
        function onIsPlayingChanged() { root.resync(); }
    }

    // The MPRIS spec deliberately leaves Position out of PropertiesChanged,
    // so it has to be polled. Players that ignore the poll get counted up
    // locally instead.
    Timer {
        interval: 1000
        repeat: true
        running: root.visible && root.length > 0
        onTriggered: {
            const raw = Media.player && Media.player.positionSupported
                ? Media.player.position
                : -1;

            if (raw >= 0 && raw !== root.lastRaw) {
                root.lastRaw = raw;
                root.estimatedPosition = raw;
            } else if (Media.playing) {
                root.estimatedPosition = Math.min(root.length, root.estimatedPosition + 1);
            }
        }
    }

    // ---- cover -------------------------------------------------------

    // Qt's `clip: true` on a rounded Rectangle clips to the bounding box,
    // not the rounded shape, which leaves square corners on album art.
    // ClippingRectangle clips to the actual radius.
    ClippingRectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(root.width, root.coverSize)
        height: width
        radius: Theme.radiusLg
        color: Theme.panel

        Image {
            id: art
            anchors.fill: parent
            source: Media.artUrl
            visible: Media.artUrl !== "" && status === Image.Ready
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }

        Icon {
            anchors.centerIn: parent
            visible: !art.visible
            text: "󰎆"
            size: 40
            color: Theme.textFaint
        }
    }

    // ---- track text --------------------------------------------------

    Column {
        width: parent.width
        spacing: 2

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Media.title !== "" ? Media.title : "Nothing playing"
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: Media.artist !== ""
            text: Media.artist
            color: Theme.textDim
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: Media.identity !== ""
            text: Media.identity
            color: Theme.textFaint
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            elide: Text.ElideRight
        }
    }

    // ---- seek --------------------------------------------------------

    Item {
        width: parent.width
        // Slider is 22px and the timestamps sit under it, so the row needs
        // room for both or they collide.
        height: 38
        visible: root.length > 0

        Slider {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            value: root.length > 0 ? root.estimatedPosition / root.length : 0
            enabled: Media.player ? Media.player.canSeek : false
            onMoved: v => {
                if (Media.player && Media.player.canSeek) {
                    Media.player.position = v * root.length;
                    root.estimatedPosition = v * root.length;
                }
            }
        }

        Text {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            text: root.fmt(root.estimatedPosition)
            color: Theme.textFaint
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
        }

        Text {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            text: root.fmt(root.length)
            color: Theme.textFaint
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
        }
    }

    // ---- transport ---------------------------------------------------

    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 12

        CtlButton {
            glyph: "󰒮"
            active: Media.canPrev
            onClicked: Media.previous()
        }

        CtlButton {
            glyph: Media.playing ? "󰏤" : "󰐊"
            active: Media.canToggle
            primary: true
            onClicked: Media.playPause()
        }

        CtlButton {
            glyph: "󰒭"
            active: Media.canNext
            onClicked: Media.next()
        }
    }

    component CtlButton: Rectangle {
        id: ctl

        property string glyph: ""
        property bool active: true
        property bool primary: false

        signal clicked

        width: ctl.primary ? 40 : 34
        height: ctl.primary ? 40 : 34
        radius: width / 2

        color: !ctl.active
            ? "transparent"
            : ctl.primary
                ? (ctlMouse.containsMouse ? Theme.accent : Theme.panelHi)
                : (ctlMouse.containsMouse ? Theme.panelHi : "transparent")

        Behavior on color { ColorAnimation { duration: Theme.animFast } }

        Icon {
            anchors.centerIn: parent
            text: ctl.glyph
            size: ctl.primary ? 18 : 16
            color: !ctl.active
                ? Theme.textFaint
                : ctl.primary && ctlMouse.containsMouse ? Theme.base : Theme.text
        }

        MouseArea {
            id: ctlMouse
            anchors.fill: parent
            enabled: ctl.active
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ctl.clicked()
        }
    }
}
