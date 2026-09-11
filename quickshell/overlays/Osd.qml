import QtQuick
import Quickshell
import qs.services
import qs.ui

// Transient overlay for the volume and brightness keys, which otherwise
// change things with no feedback at all.
//
// Shows near the bottom of whichever display holds the focused workspace,
// and hides itself again after a moment.
PanelWindow {
    id: osd

    required property var screenData
    screen: screenData

    readonly property string screenName: screenData ? screenData.name : ""

    // "volume" | "brightness"
    property string kind: ""
    property bool showing: false

    anchors {
        bottom: true
        left: true
        right: true
    }

    margins.bottom: 90

    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    visible: osd.showing
        && (Niri.focusedOutput === "" || Niri.focusedOutput === osd.screenName)

    implicitHeight: 54
    // Only the pill should take clicks; the rest of the strip must fall
    // through to the windows underneath.
    mask: Region { item: pill }

    function flash(which) {
        osd.kind = which;
        osd.showing = true;
        hideTimer.restart();
    }

    Timer {
        id: hideTimer
        interval: 1600
        onTriggered: osd.showing = false
    }

    // ---- triggers ------------------------------------------------------
    // Each watcher ignores its first firing: property bindings evaluate at
    // startup, and without this the OSD would flash on login.

    Connections {
        target: Audio
        enabled: Audio.ready

        property bool primed: false

        function onVolumeChanged() {
            if (!primed) { primed = true; return; }
            osd.flash("volume");
        }

        function onMutedChanged() {
            if (!primed) { primed = true; return; }
            osd.flash("volume");
        }
    }

    Connections {
        target: Brightness
        enabled: Brightness.ready

        property bool primed: false

        function onPercentChanged() {
            if (!primed) { primed = true; return; }
            osd.flash("brightness");
        }
    }

    // ---- the pill ------------------------------------------------------

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter

        width: 260
        height: 46
        radius: height / 2
        color: Theme.popupBg
        border.width: 1
        border.color: Theme.border

        readonly property bool isVolume: osd.kind === "volume"
        readonly property int value: pill.isVolume
            ? (Audio.muted ? 0 : Audio.volumePercent)
            : Brightness.percent

        Icon {
            id: osdIcon
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter

            text: pill.isVolume
                ? (Audio.muted
                    ? "󰖁"
                    : Audio.volumePercent >= 50 ? "󰕾" : Audio.volumePercent > 0 ? "󰖀" : "󰕿")
                : "󰃟"
            size: 18
            color: pill.isVolume && Audio.muted ? Theme.textFaint : Theme.text
        }

        Rectangle {
            id: track
            anchors.left: osdIcon.right
            anchors.leftMargin: 14
            anchors.right: valueLabel.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            height: 6
            radius: 3
            color: Theme.border

            Rectangle {
                width: track.width * Math.max(0, Math.min(1, pill.value / 100))
                height: parent.height
                radius: parent.radius
                color: pill.isVolume
                    ? (Audio.muted ? Theme.textFaint : Theme.accent)
                    : Theme.warn

                Behavior on width {
                    NumberAnimation { duration: Theme.animFast }
                }
            }
        }

        Text {
            id: valueLabel
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 42
            horizontalAlignment: Text.AlignRight
            text: pill.isVolume && Audio.muted ? "muted" : pill.value + "%"
            color: Theme.textDim
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
        }
    }
}
