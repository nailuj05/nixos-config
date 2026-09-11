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

    Icon {
        height: parent.height
        visible: Battery.available
        text: Battery.icon
        size: 15
        color: Battery.color
    }

    Text {
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        visible: Battery.available
        text: Battery.percent + "%"
        color: Battery.color
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
    }
}
