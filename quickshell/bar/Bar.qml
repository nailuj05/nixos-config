import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.ui

PanelWindow {
    id: bar

    required property var modelData
    screen: modelData

    readonly property string screenName: modelData ? modelData.name : ""

    // Every direct child of the three rows gets this height. Items inside a
    // Row may not use anchors, so uniform heights are what keeps them
    // vertically aligned.
    readonly property int itemHeight: Theme.barHeight - 8

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: Theme.barHeight
    color: "transparent"

    // Holds the wayland idle-inhibit lock while the toggle is on. It has to
    // be attached to a real surface, which is what this window provides.
    IdleInhibitor {
        window: bar
        enabled: ShellState.idleInhibited
    }

    Rectangle {
        anchors.fill: parent
        color: Theme.barBg

        // Hairline separator instead of a drop shadow - cheaper and quieter.
        Rectangle {
            anchors.bottom: parent.bottom
            width: parent.width
            height: 1
            color: Qt.rgba(1, 1, 1, 0.06)
        }

        // ---- left ----------------------------------------------------
        Row {
            id: leftRow
            anchors.left: parent.left
            anchors.leftMargin: Theme.padding + 2
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.gap + 6

            Workspaces {
                id: workspacesItem
                screenName: bar.screenName
                height: bar.itemHeight
            }

            WindowTitle {
                height: bar.itemHeight
                // Stop before the centre cluster.
                maxWidth: Math.max(
                    80,
                    clockItem.x - leftRow.x - workspacesItem.width - leftRow.spacing - 24)
            }
        }

        // ---- centre --------------------------------------------------
        // Time, now-playing and date are a single button; see ClockItem.
        ClockItem {
            id: clockItem
            screenName: bar.screenName
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            height: bar.itemHeight
        }

        // ---- right ---------------------------------------------------
        Row {
            id: rightRow
            anchors.right: parent.right
            anchors.rightMargin: Theme.padding
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.gap


            // Only present while something is inhibiting idle, as a reminder
            // that the screen will not blank.
            BarItem {
                height: bar.itemHeight
                visible: ShellState.idleInhibited
                onClicked: ShellState.idleInhibited = false

                Icon {
                    height: parent.height
                    text: "󰅶"
                    size: 15
                    color: Theme.warn
                }
            }

            TrayItems {
                barWindow: bar
                height: bar.itemHeight
            }

            KdeConnectItem { height: bar.itemHeight; screenName: bar.screenName }

            NotifBell { height: bar.itemHeight; screenName: bar.screenName }

            StatusCluster { height: bar.itemHeight; screenName: bar.screenName }

            PowerItem { height: bar.itemHeight; screenName: bar.screenName }
        }
    }
}
