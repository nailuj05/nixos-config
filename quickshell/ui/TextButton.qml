import QtQuick
import qs.services

// Small outlined text button used in popout headers and device rows.
Rectangle {
    id: root

    property alias text: label.text
    property bool accented: false
    property bool enabled: true

    signal clicked

    implicitWidth: label.implicitWidth + 16
    implicitHeight: 22
    radius: Theme.radius
    opacity: root.enabled ? 1 : 0.4
    color: mouse.containsMouse && root.enabled
        ? Theme.panelHi
        : root.accented ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18) : "transparent"
    border.width: 1
    border.color: Theme.border

    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Text {
        id: label
        anchors.centerIn: parent
        color: root.accented ? Theme.accent : Theme.textDim
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
