import QtQuick
import Quickshell
import qs.services
import qs.ui

PanelCard {
    id: root

    implicitWidth: 220
    spacing: 2

    function run(cmd) {
        ShellState.close();
        Quickshell.execDetached(cmd);
    }

    Repeater {
        model: [
            { icon: "󰌾", label: "Lock",      cmd: ["swaylock"],                danger: false },
            { icon: "󰤄", label: "Suspend",   cmd: ["systemctl", "suspend"],    danger: false },
            // Writes RAM to the encrypted swap partition; boot.resumeDevice
            // in configuration.nix is what lets the initrd find it again.
            { icon: "󰜗", label: "Hibernate", cmd: ["systemctl", "hibernate"],  danger: false },
            { icon: "󰗽", label: "Log out",   cmd: ["niri", "msg", "action", "quit", "--skip-confirmation"], danger: false },
            { icon: "󰜉", label: "Reboot",    cmd: ["systemctl", "reboot"],     danger: true },
            { icon: "󰐥", label: "Shut down", cmd: ["systemctl", "poweroff"],   danger: true }
        ]

        delegate: Rectangle {
            id: row
            required property var modelData

            width: root.width - root.padding * 2
            height: 38
            radius: Theme.radius
            color: mouse.containsMouse
                ? (row.modelData.danger
                    ? Qt.rgba(Theme.crit.r, Theme.crit.g, Theme.crit.b, 0.16)
                    : Theme.panelHi)
                : "transparent"

            Behavior on color { ColorAnimation { duration: Theme.animFast } }

            Icon {
                id: glyph
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.icon
                size: 16
                color: mouse.containsMouse && row.modelData.danger ? Theme.crit : Theme.textDim
            }

            Text {
                anchors.left: glyph.right
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.label
                color: mouse.containsMouse && row.modelData.danger ? Theme.crit : Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.run(row.modelData.cmd)
            }
        }
    }
}
