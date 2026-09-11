import QtQuick
import Quickshell
import qs.services
import qs.ui

PanelCard {
    id: root

    implicitWidth: 380
    spacing: 10

    // ---- header ---------------------------------------------------------

    Item {
        width: parent.width
        height: 22

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: Notifs.count > 0 ? "Notifications (" + Notifs.count + ")" : "Notifications"
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4

            TextButton {
                text: Notifs.dnd ? "Silenced" : "Silence"
                accented: Notifs.dnd
                onClicked: Notifs.dnd = !Notifs.dnd
            }

            TextButton {
                text: "Clear"
                visible: Notifs.count > 0
                onClicked: Notifs.clearHistory()
            }
        }
    }

    // ---- empty state -----------------------------------------------------

    Item {
        width: parent.width
        height: 80
        visible: Notifs.count === 0

        Column {
            anchors.centerIn: parent
            spacing: 6

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "󰂚"
                size: 24
                color: Theme.textFaint
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Nothing to catch up on"
                color: Theme.textFaint
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
            }
        }
    }

    // ---- list -------------------------------------------------------------

    Flickable {
        width: parent.width
        visible: Notifs.count > 0
        height: Math.min(contentHeight, 420)
        contentHeight: listColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: listColumn
            width: parent.width
            spacing: 6

            Repeater {
                model: Notifs.history

                delegate: NotifCard {
                    required property var modelData

                    width: listColumn.width
                    notif: modelData
                    standalone: false
                    onDismissed: Notifs.dismiss(modelData)
                }
            }
        }
    }
}
