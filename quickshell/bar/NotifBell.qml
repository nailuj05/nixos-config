import QtQuick
import qs.services
import qs.ui

// Notification centre trigger. Shows a dot when something is waiting.
BarItem {
    id: root

    required property string screenName

    active: ShellState.isOpen("notifications", root.screenName)
    onClicked: ShellState.toggle("notifications", root.screenName)
    onRightClicked: Notifs.dnd = !Notifs.dnd

    Item {
        width: 18
        height: parent.height

        Icon {
            anchors.centerIn: parent
            text: Notifs.dnd ? "󰂛" : Notifs.count > 0 ? "󰂚" : "󰂜"
            size: 15
            color: Notifs.dnd
                ? Theme.textFaint
                : Notifs.count > 0 ? Theme.text : Theme.textDim
        }

        Rectangle {
            visible: Notifs.count > 0 && !Notifs.dnd
            width: 6
            height: 6
            radius: 3
            color: Theme.accent
            border.width: 1.5
            border.color: Theme.base
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.topMargin: 5
            anchors.rightMargin: -1
        }
    }
}
