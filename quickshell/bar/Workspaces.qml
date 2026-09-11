import QtQuick
import qs.services

// niri workspace indicator. Dots that stretch into a capsule when focused -
// enough to read at a glance without adding chrome to the bar.
Row {
    id: root

    required property string screenName

    spacing: 5

    Repeater {
        model: Niri.workspacesFor(root.screenName)

        delegate: Item {
            id: dot
            required property var modelData

            readonly property bool focused: modelData.is_focused
            readonly property bool occupied: modelData.active_window_id !== null

            width: pill.width
            height: root.height

            Rectangle {
                id: pill
                anchors.verticalCenter: parent.verticalCenter
                width: dot.focused ? 20 : 7
                height: 7
                radius: 4

                color: dot.modelData.is_urgent
                    ? Theme.crit
                    : dot.focused
                        ? Theme.accent
                        : dot.occupied ? Theme.textFaint : Theme.border

                Behavior on width {
                    NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
                }
                Behavior on color {
                    ColorAnimation { duration: Theme.animFast }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Niri.focusWorkspace(dot.modelData.idx)
            }
        }
    }
}
