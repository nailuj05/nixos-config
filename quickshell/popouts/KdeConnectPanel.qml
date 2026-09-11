import QtQuick
import qs.services
import qs.ui

PanelCard {
    id: root

    implicitWidth: 340
    spacing: 10

    // ---- header ---------------------------------------------------------

    Item {
        width: parent.width
        height: 22

        Text {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: "KDE Connect"
            color: Theme.text
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
            font.weight: Font.DemiBold
        }

        TextButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "Rescan"
            onClicked: KdeConnect.rescan()
        }
    }

    // ---- empty states ----------------------------------------------------

    Item {
        width: parent.width
        height: 76
        visible: KdeConnect.devices.length === 0

        Column {
            anchors.centerIn: parent
            spacing: 6

            Icon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: KdeConnect.available ? "󰄡" : "󰅛"
                size: 24
                color: Theme.textFaint
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: !KdeConnect.loaded
                    ? "Looking…"
                    : KdeConnect.available
                        ? "No devices on this network"
                        : "kdeconnectd is not running"
                color: Theme.textFaint
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
            }
        }
    }

    // ---- devices ---------------------------------------------------------

    Column {
        width: parent.width
        spacing: 6

        Repeater {
            model: KdeConnect.devices

            delegate: Rectangle {
                id: card
                required property var modelData

                readonly property var dev: card.modelData
                readonly property bool live: card.dev.paired && card.dev.reachable

                width: parent.width
                implicitHeight: body.implicitHeight + 20
                radius: Theme.radius
                color: Theme.panelHi
                border.width: 1
                border.color: card.dev.pairRequestedByPeer ? Theme.accent : "transparent"

                Column {
                    id: body
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 8

                    // name + status
                    Item {
                        width: parent.width
                        height: 30

                        Icon {
                            id: devIcon
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            text: KdeConnect.deviceIcon(card.dev)
                            size: 18
                            color: card.live ? Theme.accent : Theme.textFaint
                        }

                        Column {
                            anchors.left: devIcon.right
                            anchors.leftMargin: 10
                            anchors.right: charge.left
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 1

                            Text {
                                width: parent.width
                                text: card.dev.name
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize
                                font.weight: Font.DemiBold
                                elide: Text.ElideRight
                            }

                            Text {
                                width: parent.width
                                text: {
                                    if (card.dev.pairRequestedByPeer)
                                        return "Wants to pair";
                                    if (card.dev.pairRequested)
                                        return "Pairing…";
                                    if (!card.dev.paired)
                                        return "Not paired";
                                    if (!card.dev.reachable)
                                        return "Offline";
                                    const sig = card.dev.signal;
                                    return sig && sig.type ? "Connected · " + sig.type : "Connected";
                                }
                                color: card.dev.pairRequestedByPeer ? Theme.accent : Theme.textFaint
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm
                                elide: Text.ElideRight
                            }
                        }

                        Row {
                            id: charge
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 5
                            visible: card.live && (card.dev.battery !== undefined || card.dev.signal !== undefined)

                            Icon {
                                visible: card.dev.signal !== undefined
                                text: KdeConnect.signalIcon(card.dev.signal)
                                size: 15
                                color: Theme.textDim
                            }

                            Icon {
                                visible: card.dev.battery !== undefined
                                text: KdeConnect.batteryIcon(card.dev.battery)
                                size: 15
                                color: card.dev.battery === undefined
                                    ? Theme.textFaint
                                    : card.dev.battery.charging
                                        ? Theme.good
                                        : card.dev.battery.charge <= 15 ? Theme.crit : Theme.text
                            }

                            Text {
                                visible: card.dev.battery !== undefined
                                text: (card.dev.battery === undefined ? 0 : card.dev.battery.charge) + "%"
                                color: Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm
                                font.weight: Font.Medium
                            }
                        }
                    }

                    // actions
                    Flow {
                        width: parent.width
                        spacing: 4

                        TextButton {
                            text: "Accept"
                            accented: true
                            visible: card.dev.pairRequestedByPeer
                            onClicked: KdeConnect.acceptPairing(card.dev.id)
                        }

                        TextButton {
                            text: "Reject"
                            visible: card.dev.pairRequestedByPeer
                            onClicked: KdeConnect.rejectPairing(card.dev.id)
                        }

                        TextButton {
                            text: "Pair"
                            visible: !card.dev.paired && !card.dev.pairRequestedByPeer
                            enabled: !card.dev.pairRequested && card.dev.reachable
                            onClicked: KdeConnect.pair(card.dev.id)
                        }

                        TextButton {
                            text: "Ring"
                            visible: card.live && card.dev.plugins.indexOf("findmyphone") !== -1
                            onClicked: KdeConnect.ring(card.dev.id)
                        }

                        // Mounts over sshfs and opens the mount point in the
                        // file manager, rather than KDE's own KIO browser.
                        TextButton {
                            text: card.dev.sftp && card.dev.sftp.mounted ? "Unmount" : "Files"
                            visible: card.live && card.dev.plugins.indexOf("sftp") !== -1
                            onClicked: card.dev.sftp && card.dev.sftp.mounted
                                ? KdeConnect.unmount(card.dev.id)
                                : KdeConnect.browse(card.dev.id)
                        }

                        TextButton {
                            text: "Ping"
                            visible: card.live && card.dev.plugins.indexOf("ping") !== -1
                            onClicked: KdeConnect.ping(card.dev.id)
                        }

                        TextButton {
                            text: "Unpair"
                            visible: card.dev.paired && !card.dev.pairRequestedByPeer
                            onClicked: KdeConnect.unpair(card.dev.id)
                        }
                    }
                }
            }
        }
    }
}
