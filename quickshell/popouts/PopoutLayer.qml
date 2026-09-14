import QtQuick
import Quickshell
import qs.services

// One fullscreen surface per screen that hosts every popout.
//
// It starts below the bar rather than covering it, so the bar stays
// clickable while a panel is open - clicking a different bar button swaps
// panels, clicking the same one closes.
PanelWindow {
    id: layer

    required property var screenData
    screen: screenData

    readonly property string screenName: screenData ? screenData.name : ""

    // Panel state is per screen, so a second monitor does not mirror the
    // open panel.
    readonly property bool showing: ShellState.openPanel !== ""
        && ShellState.openScreen === layer.screenName

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    margins.top: Theme.barHeight

    // The bar reserves its strip already; this must not reserve anything.
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    visible: layer.showing
    // Keyboard input only reaches a layer surface that asks for it. Quick
    // settings needs it for the Wi-Fi passphrase field, the power menu for
    // arrow-key navigation. Everything else stays unfocusable, so opening a
    // panel does not pull focus out of the window you were working in.
    focusable: layer.showing
        && (ShellState.openPanel === "quicksettings" || ShellState.openPanel === "power")

    // Click anywhere outside the card to dismiss.
    MouseArea {
        anchors.fill: parent
        onClicked: ShellState.close()
    }

    Item {
        id: holder

        width: card.implicitWidth
        height: card.implicitHeight

        // The calendar hangs off the centred clock; everything else is
        // triggered from the right-hand cluster.
        x: ShellState.openPanel === "calendar"
            ? (layer.width - width) / 2
            : layer.width - width - Theme.popupMargin

        y: Theme.popupMargin

        opacity: layer.showing ? 1 : 0
        transform: Translate {
            y: holder.opacity === 1 ? 0 : -8
            Behavior on y { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }
        }

        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

        // Declared BEFORE the loader so it sits *behind* the card. It stops
        // clicks on empty parts of the card reaching the dismiss handler
        // underneath - if it were declared after, it would be on top and
        // would swallow every click meant for the panel's own controls.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: {}
        }

        Loader {
            id: card
            active: layer.showing

            sourceComponent: {
                switch (ShellState.openPanel) {
                case "calendar": return calendarPanel;
                case "quicksettings": return quickSettingsPanel;
                case "notifications": return notificationPanel;
                case "kdeconnect": return kdeConnectPanel;
                case "power": return powerPanel;
                default: return null;
                }
            }
        }
    }

    Component { id: calendarPanel; CalendarPanel {} }
    Component { id: quickSettingsPanel; QuickSettings {} }
    Component { id: notificationPanel; NotificationCenter {} }
    Component { id: kdeConnectPanel; KdeConnectPanel {} }
    Component { id: powerPanel; PowerMenu {} }
}
