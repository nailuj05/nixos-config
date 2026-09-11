import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.services

// One notification, used both for the transient toasts and for the rows in
// the notification centre.
Rectangle {
    id: root

    required property var notif
    // Toasts sit on their own; centre rows sit inside a card already.
    property bool standalone: true

    signal dismissed

    readonly property bool critical: notif.urgency === NotificationUrgency.Critical

    // The spec reserves the "default" action for clicking the notification
    // body - it is not supposed to be drawn as a button. kitty in particular
    // sends `default` with a single space as its label, which otherwise
    // renders as a mystery blank button.
    readonly property var defaultAction: {
        for (const a of root.notif.actions)
            if (a.identifier === "default")
                return a;
        return null;
    }

    readonly property var visibleActions: {
        const out = [];
        for (const a of root.notif.actions) {
            if (a.identifier === "default")
                continue;
            if (!a.text || a.text.trim() === "")
                continue;
            out.push(a);
        }
        return out;
    }

    // Quickshell draws a magenta checkerboard for an icon name it cannot
    // resolve, and the Image still reports status Ready - so the name has to
    // be checked against the theme up front rather than after loading.
    // A bare absolute path is resolved by QML relative to the component's
    // base URL, which inside quickshell is qrc:/... - it has to carry an
    // explicit file:// scheme.
    function toUrl(p) {
        if (!p)
            return "";
        if (p.startsWith("/"))
            return "file://" + p;
        return p;
    }

    readonly property string resolvedIcon: {
        if (root.notif.image !== "")
            return root.toUrl(root.notif.image);

        const name = root.notif.appIcon;
        if (!name)
            return "";
        // Apps may pass an absolute path instead of a theme icon name.
        if (name.startsWith("/") || name.startsWith("file:"))
            return root.toUrl(name);
        return Quickshell.hasThemeIcon(name) ? Quickshell.iconPath(name) : "";
    }

    implicitHeight: layout.implicitHeight + 20
    radius: root.standalone ? Theme.radiusLg : Theme.radius

    color: root.standalone
        ? Theme.popupBg
        : hover.containsMouse ? Theme.panelHi : Theme.panel

    border.width: 1
    border.color: root.critical
        ? Qt.rgba(Theme.crit.r, Theme.crit.g, Theme.crit.b, 0.5)
        : root.standalone ? Theme.border : "transparent"

    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        cursorShape: root.defaultAction ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: e => {
            if (e.button === Qt.MiddleButton) {
                root.dismissed();
            } else if (root.defaultAction) {
                // Clicking the body is what "default" is for.
                root.defaultAction.invoke();
                root.dismissed();
            }
        }
    }

    Item {
        id: layout
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 10
        implicitHeight: textColumn.implicitHeight

        Item {
            id: appIcon
            width: 26
            height: 26

            IconImage {
                id: iconImage
                anchors.fill: parent
                implicitSize: 26
                asynchronous: true
                visible: root.resolvedIcon !== "" && iconImage.status === Image.Ready
                source: root.resolvedIcon
            }

            // No icon theme installed, or the app named an icon that does not
            // resolve - either way a glyph beats a broken-image placeholder.
            Rectangle {
                anchors.fill: parent
                visible: !iconImage.visible
                radius: 7
                color: root.critical
                    ? Qt.rgba(Theme.crit.r, Theme.crit.g, Theme.crit.b, 0.18)
                    : Theme.panelHi

                Text {
                    anchors.centerIn: parent
                    text: root.critical ? "󰀪" : "󰂚"
                    color: root.critical ? Theme.crit : Theme.textDim
                    font.family: Theme.fontFamily
                    font.pixelSize: 14
                }
            }
        }

        Column {
            id: textColumn
            anchors.left: appIcon.right
            anchors.leftMargin: 10
            anchors.right: parent.right
            spacing: 3

            // app name + age + close
            Item {
                width: parent.width
                height: 14

                Text {
                    id: appName
                    anchors.left: parent.left
                    text: root.notif.appName !== "" ? root.notif.appName : "Notification"
                    color: root.critical ? Theme.crit : Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.weight: Font.DemiBold
                }

                Text {
                    anchors.left: appName.right
                    anchors.leftMargin: 6
                    text: Notifs.ageOf(root.notif)
                    color: Theme.textFaint
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 16
                    height: 16
                    radius: 8
                    opacity: hover.containsMouse ? 1 : 0
                    color: closeMouse.containsMouse ? Theme.crit : "transparent"

                    Behavior on opacity { NumberAnimation { duration: Theme.animFast } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        color: closeMouse.containsMouse ? Theme.base : Theme.textDim
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: closeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.dismissed()
                    }
                }
            }

            Text {
                width: parent.width
                visible: root.notif.summary !== ""
                text: root.notif.summary
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.weight: Font.DemiBold
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                visible: root.notif.body !== ""
                text: root.notif.body
                color: Theme.textDim
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                // Notification bodies may contain a small HTML subset.
                textFormat: Text.StyledText
                wrapMode: Text.WordWrap
                maximumLineCount: root.standalone ? 4 : 6
                elide: Text.ElideRight
                onLinkActivated: link => Qt.openUrlExternally(link)
            }

            Row {
                spacing: 6
                visible: root.visibleActions.length > 0
                topPadding: 4

                Repeater {
                    model: root.visibleActions

                    delegate: Rectangle {
                        required property var modelData

                        implicitWidth: actionLabel.implicitWidth + 18
                        implicitHeight: 24
                        radius: Theme.radius
                        color: actionMouse.containsMouse ? Theme.accent : Theme.panelHi
                        border.width: 1
                        border.color: Theme.border

                        Behavior on color { ColorAnimation { duration: Theme.animFast } }

                        Text {
                            id: actionLabel
                            anchors.centerIn: parent
                            text: parent.modelData.text
                            color: actionMouse.containsMouse ? Theme.base : Theme.text
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSm
                        }

                        MouseArea {
                            id: actionMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                parent.modelData.invoke();
                                root.dismissed();
                            }
                        }
                    }
                }
            }
        }
    }
}
