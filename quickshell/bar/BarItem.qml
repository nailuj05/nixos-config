import QtQuick
import qs.services

// A hoverable pill in the bar. Children are laid out in a row and the
// background reacts to hover/active state.
Rectangle {
    id: root

    // Draw as if pressed - used when this item's popout is open.
    property bool active: false
    property bool interactive: true
    readonly property bool hovered: mouse.containsMouse

    property int horizontalPadding: Theme.padding
    property int spacing: 6

    signal clicked
    signal rightClicked
    signal scrolled(int delta)

    default property alias content: row.data

    implicitWidth: row.implicitWidth + root.horizontalPadding * 2
    implicitHeight: Theme.barHeight - 8

    radius: Theme.radius
    color: !root.interactive
        ? "transparent"
        : root.active
            ? Theme.press
            : mouse.containsMouse ? Theme.hover : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animFast }
    }

    // Explicit height so children can do `height: parent.height` and centre
    // their text vertically - items inside a Row may not use anchors.
    Row {
        id: row
        anchors.centerIn: parent
        height: root.height
        spacing: root.spacing
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor

        onClicked: e => {
            if (e.button === Qt.RightButton)
                root.rightClicked();
            else
                root.clicked();
        }

        onWheel: e => root.scrolled(e.angleDelta.y > 0 ? 1 : -1)
    }
}
