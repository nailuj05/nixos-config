import QtQuick
import qs.services

// Minimal horizontal slider. Emits `moved` continuously while dragging so
// volume and brightness track the pointer.
Item {
    id: root

    // 0..1
    property real value: 0
    property color fillColor: Theme.accent
    property bool enabled: true

    signal moved(real value)

    implicitHeight: 22

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: Theme.border

        Rectangle {
            width: track.width * Math.max(0, Math.min(1, root.value))
            height: track.height
            radius: track.radius
            color: root.enabled ? root.fillColor : Theme.textFaint

            Behavior on width {
                enabled: !drag.pressed
                NumberAnimation { duration: Theme.animFast }
            }
        }
    }

    Rectangle {
        id: handle
        width: 12
        height: 12
        radius: 6
        color: root.enabled ? root.fillColor : Theme.textFaint
        border.width: 2
        border.color: Theme.panel
        anchors.verticalCenter: parent.verticalCenter
        x: Math.max(0, Math.min(root.width - width,
            track.width * Math.max(0, Math.min(1, root.value)) - width / 2))
        opacity: drag.containsMouse || drag.pressed ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: Theme.animFast } }
        Behavior on x {
            enabled: !drag.pressed
            NumberAnimation { duration: Theme.animFast }
        }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        anchors.margins: -4
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        function emitAt(x) {
            root.moved(Math.max(0, Math.min(1, (x + 4) / root.width)));
        }

        onPressed: e => emitAt(e.x)
        onPositionChanged: e => {
            if (pressed)
                emitAt(e.x);
        }
    }
}
