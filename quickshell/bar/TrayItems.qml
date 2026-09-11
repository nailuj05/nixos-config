import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.services

// StatusNotifierItem tray. Left click activates, right click opens the
// application's own DBus menu.
Row {
    id: root

    // Needed as the anchor window for tray menus.
    required property var barWindow

    spacing: 10
    visible: SystemTray.items.values.length > 0

    Repeater {
        model: SystemTray.items

        delegate: Item {
            id: entry
            required property var modelData

            width: 17
            height: root.height

            IconImage {
                id: iconImage
                anchors.centerIn: parent
                implicitSize: 17
                asynchronous: true
                source: entry.modelData.icon
            }

            // Some tray items ship no usable icon; a dot beats an empty gap.
            Rectangle {
                anchors.centerIn: parent
                visible: iconImage.status !== Image.Ready
                width: 7
                height: 7
                radius: 4
                color: Theme.textFaint
            }

            QsMenuAnchor {
                id: trayMenu
                menu: entry.modelData.menu
                anchor.window: root.barWindow
                anchor.item: entry
                anchor.edges: Edges.Bottom
                anchor.gravity: Edges.Bottom
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor

                onClicked: e => {
                    const item = entry.modelData;
                    if (e.button === Qt.MiddleButton) {
                        item.secondaryActivate();
                    } else if (e.button === Qt.RightButton || item.onlyMenu) {
                        if (item.hasMenu)
                            trayMenu.open();
                    } else {
                        item.activate();
                    }
                }
            }
        }
    }
}
