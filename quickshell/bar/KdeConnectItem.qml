import QtQuick
import qs.services
import qs.ui

// Phone presence in the bar. Shown whenever KDE Connect is installed, even
// with nothing paired yet - a hidden button would mean no way to reach the
// panel and pair a first device. It stays a single dim glyph until a device
// is actually connected.
//
// The one case it hides is the daemon being absent entirely, i.e.
// programs.kdeconnect.enable = false, so turning the module off also takes
// the button out of the bar. Phrased as "hide once we know it is missing"
// rather than "show once available" so it does not flicker in at startup.
BarItem {
    id: root

    required property string screenName

    readonly property var dev: KdeConnect.primary

    visible: !(KdeConnect.loaded && !KdeConnect.available)
    active: ShellState.isOpen("kdeconnect", root.screenName)
    onClicked: ShellState.toggle("kdeconnect", root.screenName)
    // Quick access to the one action you actually want in a hurry.
    onRightClicked: if (root.dev) KdeConnect.ring(root.dev.id)

    spacing: 5

    Icon {
        height: parent.height
        text: root.dev ? KdeConnect.deviceIcon(root.dev) : "󰄢"
        size: 15
        // Accented only when something is connected, so an unused shell just
        // shows a quiet glyph rather than a lit-up button.
        color: root.dev
            ? Theme.accent
            : KdeConnect.pairRequests.length > 0 ? Theme.warn : Theme.textFaint
    }

    Icon {
        height: parent.height
        visible: root.dev !== null && root.dev.battery !== undefined
        text: root.dev && root.dev.battery ? KdeConnect.batteryIcon(root.dev.battery) : ""
        size: 15
        color: !root.dev || !root.dev.battery
            ? Theme.textFaint
            : root.dev.battery.charging
                ? Theme.good
                : root.dev.battery.charge <= 15 ? Theme.crit : Theme.text
    }

    Text {
        height: parent.height
        verticalAlignment: Text.AlignVCenter
        visible: root.dev !== null && root.dev.battery !== undefined
        text: root.dev && root.dev.battery ? root.dev.battery.charge + "%" : ""
        color: root.dev && root.dev.battery && root.dev.battery.charge <= 15 ? Theme.crit : Theme.text
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSize
        font.weight: Font.Medium
    }
}
