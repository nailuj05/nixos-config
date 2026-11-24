import QtQuick
import qs.services

// niri workspace indicator, shaped like niri's own layout: the number is the
// workspace (niri stacks those vertically), the dots are the columns of that
// workspace's scrolling strip, left to right. The focused column stretches
// into a capsule.
Row {
    id: root

    required property string screenName

    spacing: 8

    // The workspace this output is showing - not Niri.focusedWorkspaceId,
    // which belongs to whichever monitor has focus.
    readonly property var workspace: {
        const list = Niri.workspacesFor(root.screenName);
        return list.find(w => w.is_active) ?? list.find(w => w.is_focused) ?? null;
    }

    readonly property var columns: workspace
        ? Niri.columnsFor(workspace.id, workspace.active_window_id)
        : []

    readonly property bool columnFocused: columns.some(c => c.focused)

    // Urgency on a workspace that is currently off-screen would otherwise be
    // invisible, so it colours the number instead.
    readonly property bool anyUrgent:
        Niri.workspacesFor(root.screenName).some(w => w.is_urgent)

    Text {
        id: wsNumber
        anchors.verticalCenter: parent.verticalCenter

        text: root.workspace ? String(root.workspace.idx) : "-"
        color: root.anyUrgent ? Theme.crit : Theme.accent
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.bold: true

        Behavior on color {
            ColorAnimation { duration: Theme.animFast }
        }

        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            cursorShape: Qt.PointingHandCursor
            onClicked: Niri.toggleOverview()
        }
    }

    Row {
        id: dots
        height: root.height
        spacing: 5

        Repeater {
            // A count model, not the array itself: binding to the array
            // would rebuild every delegate on each change and the capsule
            // would pop instead of stretching.
            model: root.columns.length

            delegate: Item {
                id: dot
                required property int index

                readonly property var column: root.columns[dot.index] ?? null

                // Falls back to the workspace's active column when the
                // focused window is on another output.
                readonly property bool focused: !!column
                    && (column.focused || (!root.columnFocused && column.active))

                width: pill.width
                height: dots.height

                Rectangle {
                    id: pill
                    anchors.verticalCenter: parent.verticalCenter
                    width: dot.focused ? 20 : 7
                    height: 7
                    radius: 4

                    color: dot.column && dot.column.urgent
                        ? Theme.crit
                        : dot.focused ? Theme.accent : Theme.textFaint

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
                    // focus-column acts on the focused workspace, so an
                    // unfocused output only gets the workspace switch.
                    onClicked: {
                        if (!root.workspace || !dot.column)
                            return;
                        if (root.workspace.is_focused)
                            Niri.focusColumn(dot.column.col);
                        else
                            Niri.focusWorkspace(root.workspace.idx);
                    }
                }
            }
        }

        // Placeholder so an empty workspace still reads as "no columns here"
        // rather than as a missing indicator.
        Rectangle {
            visible: root.columns.length === 0
            anchors.verticalCenter: parent.verticalCenter
            width: 7
            height: 7
            radius: 4
            color: Theme.border
        }
    }
}
