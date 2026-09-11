import QtQuick
import qs.services
import qs.ui

BarItem {
    id: root

    required property string screenName

    active: ShellState.isOpen("power", root.screenName)
    onClicked: ShellState.toggle("power", root.screenName)

    Icon {
        height: parent.height
        text: "󰐥"
        size: 15
        color: root.hovered || root.active ? Theme.crit : Theme.textDim

        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }
}
