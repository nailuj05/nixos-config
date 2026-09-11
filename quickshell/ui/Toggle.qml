import QtQuick
import qs.services

// Square-ish tile used for the on/off row at the top of quick settings.
Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property bool active: false
    property bool busy: false

    signal clicked
    signal secondaryClicked

    implicitHeight: 56
    radius: Theme.radius

    color: root.active
        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.18)
        : mouse.containsMouse ? Theme.panelHi : Theme.panel

    border.width: 1
    border.color: root.active
        ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
        : Theme.border

    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    Behavior on border.color { ColorAnimation { duration: Theme.animFast } }

    Column {
        anchors.centerIn: parent
        spacing: 3

        Icon {
            id: iconGlyph
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.icon
            size: 17
            color: root.active ? Theme.accent : Theme.textDim

            // Quiet pulse while scanning/connecting. Deliberately not a spin -
            // a rotating icon in the corner of the eye is hard to ignore.
            SequentialAnimation on opacity {
                running: root.busy
                loops: Animation.Infinite
                onStopped: iconGlyph.opacity = 1

                NumberAnimation { to: 0.45; duration: 800; easing.type: Easing.InOutQuad }
                NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutQuad }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            color: root.active ? Theme.text : Theme.textDim
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            elide: Text.ElideRight
            width: Math.min(implicitWidth, root.width - 10)
            horizontalAlignment: Text.AlignHCenter
        }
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
