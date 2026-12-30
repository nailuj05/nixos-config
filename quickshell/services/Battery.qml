pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property var device: UPower.displayDevice
    readonly property bool available: root.device !== null && root.device.isLaptopBattery

    // -1 off. Forces a discharging charge level so the bar badge and the
    // alarm can be checked without running the battery down.
    property int preview: -1

    // Quickshell normalises percentage to 0..1, even though UPower's own
    // DBus property is 0..100.
    readonly property int percent: root.preview >= 0
        ? root.preview
        : root.device ? Math.round(root.device.percentage * 100) : 0

    readonly property bool charging: root.preview < 0
        && root.device
        && (root.device.state === UPowerDeviceState.Charging
            || root.device.state === UPowerDeviceState.PendingCharge)

    readonly property bool full: root.preview < 0
        && root.device
        && root.device.state === UPowerDeviceState.FullyCharged

    readonly property bool low: !root.charging && root.percent <= 20
    readonly property bool critical: !root.charging && root.percent <= 10

    // UPower reports these in seconds; 0 means "unknown".
    readonly property real secsRemaining: !root.device
        ? 0
        : root.charging ? root.device.timeToFull : root.device.timeToEmpty

    readonly property string timeRemaining: {
        const s = root.secsRemaining;
        if (!s || s <= 0)
            return "";
        const h = Math.floor(s / 3600);
        const m = Math.floor((s % 3600) / 60);
        if (h > 0)
            return h + "h " + m + "m";
        return m + "m";
    }

    readonly property color color: root.charging
        ? Theme.good
        : root.critical ? Theme.crit : root.low ? Theme.warn : Theme.text

    readonly property string icon: {
        if (root.charging)
            return "󰂄";
        const ramp = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
        return ramp[Math.min(10, Math.max(0, Math.round(root.percent / 10)))];
    }
}
