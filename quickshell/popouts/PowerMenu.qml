import QtQuick
import Quickshell
import qs.services
import qs.ui

PanelCard {
    id: root

    implicitWidth: 220
    spacing: 2

    readonly property var actions: [
        { icon: "󰌾", label: "Lock",      cmd: ["swaylock"],                danger: false },
        { icon: "󰤄", label: "Suspend",   cmd: ["systemctl", "suspend"],    danger: false },
        // Writes RAM to the encrypted swap partition; boot.resumeDevice
        // in configuration.nix is what lets the initrd find it again.
        { icon: "󰜗", label: "Hibernate", cmd: ["systemctl", "hibernate"],  danger: false },
        { icon: "󰗽", label: "Log out",   cmd: ["niri", "msg", "action", "quit", "--skip-confirmation"], danger: false },
        { icon: "󰜉", label: "Reboot",    cmd: ["systemctl", "reboot"],     danger: true },
        { icon: "󰐥", label: "Shut down", cmd: ["systemctl", "poweroff"],   danger: true }
    ]

    // One cursor shared by the keyboard and the mouse, rather than a
    // separate keyboard highlight, so hovering and then pressing Enter can
    // never run a different entry than the one lit up.
    //
    // PopoutLayer's Loader rebuilds this card on every open, so it is back
    // on Lock each time without any explicit reset. Lock is deliberately
    // first: whatever the menu opens on is what a stray Enter would run.
    property int selected: 0

    focus: true
    Component.onCompleted: forceActiveFocus()

    function run(cmd) {
        ShellState.close();
        Quickshell.execDetached(cmd);
    }

    function move(delta) {
        const n = root.actions.length;
        root.selected = (root.selected + delta + n) % n;
    }

    function activate() {
        root.run(root.actions[root.selected].cmd);
    }

    Keys.onUpPressed: root.move(-1)
    Keys.onDownPressed: root.move(1)
    Keys.onReturnPressed: root.activate()
    // The numpad's own Enter arrives as a separate key.
    Keys.onEnterPressed: root.activate()
    Keys.onEscapePressed: ShellState.close()

    Repeater {
        model: root.actions

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index

            readonly property bool highlighted: root.selected === row.index

            width: root.width - root.padding * 2
            height: 38
            radius: Theme.radius
            color: row.highlighted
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
                color: row.highlighted && row.modelData.danger ? Theme.crit : Theme.textDim
            }

            Text {
                anchors.left: glyph.right
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.label
                color: row.highlighted && row.modelData.danger ? Theme.crit : Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                // Not onEntered: if the pointer already happens to be over a
                // row when the menu opens, entered never fires, but
                // containsMouse still flips to true.
                onContainsMouseChanged: if (mouse.containsMouse) root.selected = row.index
                onClicked: root.run(row.modelData.cmd)
            }
        }
    }
}
