import QtQuick
import Quickshell
import qs.services
import qs.ui

// Transient notification popups, top right, below the bar.
PanelWindow {
    id: toasts

    required property var screenData
    screen: screenData

    anchors {
        top: true
        right: true
    }

    margins.top: Theme.barHeight + Theme.popupMargin
    margins.right: Theme.popupMargin

    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    readonly property string screenName: screenData ? screenData.name : ""

    // A zero-size window still maps a surface, so hide it outright when
    // there is nothing to show. On a multi-monitor setup, only the display
    // holding the focused workspace gets the toasts, rather than all of
    // them showing the same notification at once.
    visible: Notifs.popups.length > 0
        && (Niri.focusedOutput === "" || Niri.focusedOutput === toasts.screenName)

    implicitWidth: 360
    implicitHeight: Math.max(1, column.implicitHeight)

    // Only the cards should take clicks - the gaps between them must fall
    // through to whatever is underneath.
    mask: Region {
        item: column
    }

    Column {
        id: column
        width: parent.width
        spacing: 8

        Repeater {
            model: Notifs.popups

            delegate: NotifCard {
                id: card
                required property var modelData

                width: column.width
                notif: modelData
                standalone: true

                onDismissed: Notifs.dismiss(modelData)

                // Slide in from the right, fade out on the way back.
                opacity: 0
                x: 20

                Component.onCompleted: {
                    card.opacity = 1;
                    card.x = 0;
                }

                Behavior on opacity { NumberAnimation { duration: Theme.animNormal } }
                Behavior on x {
                    NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
                }
            }
        }
    }
}
