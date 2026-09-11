import QtQuick
import qs.services

// One entry in the Wi-Fi / Bluetooth lists.
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool busy: false
    property string trailing: ""

    signal clicked
    signal secondaryClicked

    implicitHeight: 40
    radius: Theme.radius
    color: mouse.containsMouse ? Theme.panelHi : "transparent"

    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Icon {
        id: leading
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: root.icon
        size: 16
        color: root.active ? Theme.accent : Theme.textDim

        // Pulse rather than spin, matching Toggle.
        SequentialAnimation on opacity {
            running: root.busy
            loops: Animation.Infinite
            onStopped: leading.opacity = 1

            NumberAnimation { to: 0.45; duration: 800; easing.type: Easing.InOutQuad }
            NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutQuad }
        }
    }

    Column {
        anchors.left: leading.right
        anchors.leftMargin: 10
        anchors.right: trailingText.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: root.title
            color: root.active ? Theme.text : Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.weight: root.active ? Font.DemiBold : Font.Normal
            elide: Text.ElideRight
        }

        Text {
            width: parent.width
            visible: root.subtitle !== ""
            text: root.subtitle
            color: Theme.textFaint
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            elide: Text.ElideRight
        }
    }

    Text {
        id: trailingText
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        text: root.trailing
        color: Theme.textFaint
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: e => {
            if (e.button === Qt.RightButton)
                root.secondaryClicked();
            else
                root.clicked();
        }
    }
}
