import QtQuick
import Quickshell
import qs.services
import qs.ui

// Time, now-playing, date - one button. The player sits between the time and
// the date and disappears entirely when nothing is playing (a Row skips
// invisible children, so no stray gap is left behind).
//
// Opens the calendar popout, which carries the full player.
BarItem {
    id: root

    required property string screenName

    property int maxTrackWidth: 170

    active: ShellState.isOpen("calendar", root.screenName)

    onClicked: ShellState.toggle("calendar", root.screenName)
    onRightClicked: if (Media.active) Media.playPause()
    onScrolled: delta => {
        if (!Media.active)
            return;
        if (delta > 0)
            Media.next();
        else
            Media.previous();
    }

    // Minute precision - a seconds-accurate clock would wake the process
    // sixty times more often for no benefit.
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Text {
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        text: Qt.formatDateTime(clock.date, "HH:mm")
        color: Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.DemiBold
    }

    // ---- now playing ---------------------------------------------------

    Icon {
        height: parent.height
        visible: Media.active
        text: Media.playing ? "󰎈" : "󰏤"
        size: 13
        color: Media.playing ? Theme.accent : Theme.textFaint
    }

    Text {
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        visible: Media.active
        text: Media.label
        color: Theme.textDim
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
        elide: Text.ElideRight
        // Capped so a long track title cannot shove the clock across the bar.
        width: Math.min(implicitWidth, root.maxTrackWidth)
    }

    // ---- date ------------------------------------------------------------

    Text {
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        text: Qt.formatDateTime(clock.date, "ddd dd.MM")
        color: Theme.textDim
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSm
    }
}
