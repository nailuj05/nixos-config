import QtQuick
import qs.services

// Shared chrome for every popout: rounded translucent card with a hairline
// border and an optional header row.
Rectangle {
    id: root

    property string title: ""
    property int padding: 14
    property int spacing: 12

    default property alias content: column.data

    color: Theme.popupBg
    radius: Theme.radiusLg
    border.width: 1
    border.color: Theme.border

    implicitWidth: Theme.popupWidth
    implicitHeight: column.implicitHeight + root.padding * 2

    Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.padding
        spacing: root.spacing
    }
}
