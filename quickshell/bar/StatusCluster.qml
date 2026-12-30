import QtQuick
import qs.services
import qs.ui

// Network / bluetooth / volume / battery, grouped into one button that
// opens quick settings. Scrolling over it changes the volume.
BarItem {
    id: root

    required property string screenName

    active: ShellState.isOpen("quicksettings", root.screenName)
    onClicked: ShellState.toggle("quicksettings", root.screenName)
    onScrolled: delta => Audio.setVolume(Audio.volume + delta * 0.05)

    spacing: 8

    Icon {
        height: parent.height
        text: Net.icon
        size: 15
        color: Net.online ? Theme.text : Theme.textFaint
    }

    Icon {
        height: parent.height
        visible: Bt.available && Bt.enabled
        text: Bt.icon
        size: 15
        color: Bt.connected.length > 0 ? Theme.accent : Theme.textDim
    }

    Icon {
        height: parent.height
        text: Audio.muted
            ? "󰖁"
            : Audio.volumePercent >= 50 ? "󰕾" : Audio.volumePercent > 0 ? "󰖀" : "󰕿"
        size: 15
        color: Audio.muted ? Theme.textFaint : Theme.text
    }

    // Below 20% the readout becomes a filled badge rather than just tinted
    // text, and pulses once critical - a colour change alone is too easy to
    // miss in a cluster that is already multicoloured.
    Item {
        height: parent.height
        visible: Battery.available
        implicitWidth: badge.width

        readonly property bool badged: Battery.low || Battery.critical

        Rectangle {
            id: badge
            anchors.verticalCenter: parent.verticalCenter
            height: 22
            width: batteryRow.implicitWidth + (parent.badged ? 14 : 0)
            radius: 6

            color: parent.badged ? Battery.color : "transparent"
            opacity: pulse.running ? badge.pulseOpacity : 1

            property real pulseOpacity: 1

            Behavior on color {
                ColorAnimation { duration: Theme.animNormal }
            }

            SequentialAnimation {
                id: pulse
                running: Battery.critical
                loops: Animation.Infinite

                NumberAnimation {
                    target: badge; property: "pulseOpacity"
                    from: 1; to: 0.35
                    duration: Theme.animPulse
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    target: badge; property: "pulseOpacity"
                    from: 0.35; to: 1
                    duration: Theme.animPulse
                    easing.type: Easing.InOutSine
                }
            }

            Row {
                id: batteryRow
                anchors.centerIn: parent
                spacing: 5

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Battery.icon
                    size: 15
                    color: badge.parent.badged ? Theme.base : Battery.color
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    // The time left is the actionable part, so surface it once
                    // things are actually critical.
                    text: Battery.critical && Battery.timeRemaining !== ""
                        ? Battery.percent + "% · " + Battery.timeRemaining
                        : Battery.percent + "%"
                    color: badge.parent.badged ? Theme.base : Battery.color
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSize
                    font.weight: badge.parent.badged ? Font.DemiBold : Font.Medium
                }
            }
        }
    }
}
