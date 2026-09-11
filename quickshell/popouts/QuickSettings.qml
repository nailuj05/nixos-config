import QtQuick
import Quickshell
import Quickshell.Networking
import qs.services
import qs.ui

PanelCard {
    id: root

    implicitWidth: 380

    // Which list is expanded: "" | "wifi" | "bt"
    property string expanded: ""

    // Network awaiting a passphrase, if any.
    property var pendingNetwork: null
    property string pendingError: ""

    // Only scan while the user is actually looking at the list - a
    // permanent scan costs battery and keeps re-sorting the rows.
    Component.onCompleted: Net.setScanning(root.expanded === "wifi")
    onExpandedChanged: {
        Net.setScanning(root.expanded === "wifi");
        Bt.setDiscovering(root.expanded === "bt");
        if (root.expanded !== "wifi") {
            root.pendingNetwork = null;
            root.pendingError = "";
        }
    }
    Component.onDestruction: {
        Net.setScanning(false);
        Bt.setDiscovering(false);
    }

    function connectWifi(network) {
        root.pendingError = "";
        if (network.connected) {
            network.disconnect();
            return;
        }
        // A known network already has its secrets stored.
        if (network.known || network.security === WifiSecurityType.Open) {
            network.connect();
            return;
        }
        root.pendingNetwork = network;
    }

    function submitPassphrase(text) {
        if (!root.pendingNetwork || text.length === 0)
            return;
        root.pendingNetwork.connectWithPsk(text);
        root.pendingNetwork = null;
    }

    // ---- toggle tiles --------------------------------------------------

    Grid {
        width: parent.width
        columns: 4
        spacing: 8

        readonly property real cellWidth: (width - spacing * 3) / 4

        Toggle {
            width: parent.cellWidth
            icon: Net.icon
            label: Net.wifiEnabled ? "Wi-Fi" : "Off"
            active: Net.wifiEnabled
            busy: Net.wifiDevice && Net.wifiDevice.scannerEnabled && !Net.online
            onClicked: Net.setWifiEnabled(!Net.wifiEnabled)
        }

        Toggle {
            width: parent.cellWidth
            icon: Bt.icon
            label: "Bluetooth"
            active: Bt.enabled
            busy: Bt.discovering
            onClicked: Bt.setEnabled(!Bt.enabled)
        }

        Toggle {
            width: parent.cellWidth
            icon: Notifs.dnd ? "󰂛" : "󰂚"
            label: "Silence"
            active: Notifs.dnd
            onClicked: Notifs.dnd = !Notifs.dnd
        }

        Toggle {
            width: parent.cellWidth
            icon: "󰅶"
            label: "Awake"
            active: ShellState.idleInhibited
            onClicked: ShellState.idleInhibited = !ShellState.idleInhibited
        }
    }

    // ---- sliders -------------------------------------------------------

    SliderRow {
        width: parent.width
        icon: Audio.muted
            ? "󰖁"
            : Audio.volumePercent >= 50 ? "󰕾" : Audio.volumePercent > 0 ? "󰖀" : "󰕿"
        value: Audio.volume
        display: Audio.muted ? "muted" : Audio.volumePercent + "%"
        fillColor: Audio.muted ? Theme.textFaint : Theme.accent
        onMoved: v => Audio.setVolume(v)
        onIconClicked: Audio.toggleMute()
    }

    SliderRow {
        width: parent.width
        visible: Brightness.ready
        icon: "󰃟"
        value: Brightness.percent / 100
        display: Brightness.percent + "%"
        fillColor: Theme.warn
        onMoved: v => Brightness.set(v * 100)
    }

    Rectangle {
        width: parent.width
        height: 1
        color: Theme.border
    }

    // ---- Wi-Fi section --------------------------------------------------

    SectionHeader {
        width: parent.width
        icon: Net.icon
        title: "Wi-Fi"
        subtitle: Net.label
        expanded: root.expanded === "wifi"
        lit: Net.wifiEnabled
        onClicked: root.expanded = root.expanded === "wifi" ? "" : "wifi"
    }

    Column {
        width: parent.width
        spacing: 6
        visible: root.expanded === "wifi" && Net.wifiEnabled

        Text {
            visible: root.pendingError !== ""
            text: root.pendingError
            color: Theme.crit
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
        }

        // Inline passphrase prompt for a network we have no secrets for.
        Rectangle {
            width: parent.width
            height: 38
            radius: Theme.radius
            visible: root.pendingNetwork !== null
            color: Theme.panel
            border.width: 1
            border.color: Theme.accent

            Icon {
                id: keyIcon
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                text: "󰌆"
                size: 14
                color: Theme.accent
            }

            TextInput {
                id: pskField
                anchors.left: keyIcon.right
                anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter

                echoMode: TextInput.Password
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                selectionColor: Theme.accent
                clip: true

                // Grab focus as soon as the prompt appears.
                onVisibleChanged: if (visible) forceActiveFocus()
                focus: root.pendingNetwork !== null

                onAccepted: {
                    root.submitPassphrase(text);
                    text = "";
                }

                Text {
                    anchors.fill: parent
                    verticalAlignment: Text.AlignVCenter
                    visible: pskField.text === ""
                    text: "Passphrase, then Enter"
                    color: Theme.textFaint
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                }
            }
        }

        Flickable {
            width: parent.width
            height: Math.min(contentHeight, 200)
            contentHeight: wifiColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: wifiColumn
                width: parent.width

                Repeater {
                    model: Net.wifiNetworks

                    delegate: ListRow {
                        required property var modelData

                        width: wifiColumn.width
                        icon: {
                            const s = Math.round(modelData.signalStrength * 100);
                            if (s >= 75) return "󰤨";
                            if (s >= 50) return "󰤥";
                            if (s >= 25) return "󰤢";
                            return "󰤟";
                        }
                        title: modelData.name
                        active: modelData.connected
                        busy: modelData.stateChanging
                        subtitle: modelData.connected
                            ? "Connected"
                            : modelData.known ? "Saved" : ""
                        trailing: (modelData.security === WifiSecurityType.Open ? "" : "󰌆 ")
                            + Math.round(modelData.signalStrength * 100) + "%"

                        onClicked: root.connectWifi(modelData)
                        // Right click forgets a saved network.
                        onSecondaryClicked: if (modelData.known) modelData.forget()

                        Connections {
                            target: modelData
                            function onConnectionFailed(reason) {
                                root.pendingError = "Could not connect: "
                                    + ConnectionFailReason.toString(reason);
                                if (reason === ConnectionFailReason.NoSecrets)
                                    root.pendingNetwork = modelData;
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- Bluetooth section ----------------------------------------------

    SectionHeader {
        width: parent.width
        icon: Bt.icon
        title: "Bluetooth"
        subtitle: Bt.available ? Bt.label : "No adapter"
        expanded: root.expanded === "bt"
        lit: Bt.enabled
        onClicked: root.expanded = root.expanded === "bt" ? "" : "bt"
    }

    Flickable {
        width: parent.width
        height: Math.min(contentHeight, 200)
        visible: root.expanded === "bt" && Bt.enabled
        contentHeight: btColumn.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: btColumn
            width: parent.width

            Text {
                width: parent.width
                visible: Bt.sorted.length === 0
                text: Bt.discovering ? "Scanning..." : "No devices found"
                color: Theme.textFaint
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                padding: 8
            }

            Repeater {
                model: Bt.sorted

                delegate: ListRow {
                    required property var modelData

                    width: btColumn.width
                    icon: {
                        const i = modelData.icon || "";
                        if (i.includes("audio") || i.includes("headset") || i.includes("headphone"))
                            return "󰋋";
                        if (i.includes("mouse")) return "󰍽";
                        if (i.includes("keyboard")) return "󰌌";
                        if (i.includes("phone")) return "󰄜";
                        return "󰂯";
                    }
                    title: modelData.name || modelData.deviceName || modelData.address
                    active: modelData.connected
                    busy: modelData.state === BluetoothDeviceState.Connecting || modelData.pairing
                    subtitle: modelData.connected
                        ? (modelData.batteryAvailable
                            ? "Connected - " + Math.round(modelData.battery * 100) + "%"
                            : "Connected")
                        : modelData.paired ? "Paired" : ""

                    onClicked: {
                        if (modelData.connected)
                            modelData.disconnect();
                        else if (modelData.paired)
                            modelData.connect();
                        else
                            modelData.pair();
                    }
                    // Right click unpairs.
                    onSecondaryClicked: if (modelData.paired) modelData.forget()
                }
            }
        }
    }

    // ---- local components ------------------------------------------------

    component SliderRow: Item {
        id: sliderRow

        property string icon: ""
        property real value: 0
        property string display: ""
        property color fillColor: Theme.accent

        signal moved(real value)
        signal iconClicked

        implicitHeight: 26

        Rectangle {
            id: iconButton
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            height: 26
            radius: Theme.radius
            color: iconMouse.containsMouse ? Theme.panelHi : "transparent"

            Icon {
                anchors.centerIn: parent
                text: sliderRow.icon
                size: 15
                color: Theme.textDim
            }

            MouseArea {
                id: iconMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: sliderRow.iconClicked()
            }
        }

        Slider {
            anchors.left: iconButton.right
            anchors.leftMargin: 10
            anchors.right: valueLabel.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            value: sliderRow.value
            fillColor: sliderRow.fillColor
            onMoved: v => sliderRow.moved(v)
        }

        Text {
            id: valueLabel
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 46
            horizontalAlignment: Text.AlignRight
            text: sliderRow.display
            color: Theme.textDim
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
        }
    }

    component SectionHeader: Rectangle {
        id: header

        property string icon: ""
        property string title: ""
        property string subtitle: ""
        property bool expanded: false
        // Deliberately not called "enabled" - that is Item.enabled, and
        // setting it false would stop the header responding to clicks.
        property bool lit: false

        signal clicked

        implicitHeight: 40
        radius: Theme.radius
        color: headerMouse.containsMouse ? Theme.panelHi : "transparent"

        Behavior on color { ColorAnimation { duration: Theme.animFast } }

        Icon {
            id: headerIcon
            anchors.left: parent.left
            anchors.leftMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: header.icon
            size: 16
            color: header.lit ? Theme.accent : Theme.textFaint
        }

        Column {
            anchors.left: headerIcon.right
            anchors.leftMargin: 12
            anchors.right: chevron.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            spacing: 1

            Text {
                width: parent.width
                text: header.title
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
                font.weight: Font.Medium
            }

            Text {
                width: parent.width
                text: header.subtitle
                color: Theme.textFaint
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                elide: Text.ElideRight
            }
        }

        Icon {
            id: chevron
            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
            text: "󰅂"
            size: 14
            color: Theme.textFaint
            rotation: header.expanded ? 90 : 0

            Behavior on rotation { NumberAnimation { duration: Theme.animFast } }
        }

        MouseArea {
            id: headerMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: header.clicked()
        }
    }
}
