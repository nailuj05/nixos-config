pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth

// Convenience view over BlueZ's default adapter.
Singleton {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: root.adapter !== null
    readonly property bool enabled: root.adapter ? root.adapter.enabled : false
    readonly property bool discovering: root.adapter ? root.adapter.discovering : false

    readonly property var devices: root.adapter && root.adapter.devices
        ? root.adapter.devices.values
        : []

    readonly property var connected: root.devices.filter(d => d.connected)

    // Paired first, then connected, then by name - keeps the list stable
    // instead of reshuffling every time a scan result arrives.
    readonly property var sorted: root.devices.slice().sort((a, b) => {
        if (a.connected !== b.connected)
            return a.connected ? -1 : 1;
        if (a.paired !== b.paired)
            return a.paired ? -1 : 1;
        return (a.name || a.deviceName || "").localeCompare(b.name || b.deviceName || "");
    })

    readonly property string label: !root.enabled
        ? "Bluetooth off"
        : root.connected.length === 0
            ? "No device"
            : root.connected.length === 1
                ? (root.connected[0].name || root.connected[0].deviceName)
                : root.connected.length + " devices"

    readonly property string icon: !root.available
        ? "󰂲"
        : !root.enabled ? "󰂲" : root.connected.length > 0 ? "󰂱" : "󰂯"

    function setEnabled(on) {
        if (root.adapter)
            root.adapter.enabled = on;
    }

    function setDiscovering(on) {
        if (root.adapter && root.adapter.enabled)
            root.adapter.discovering = on;
    }
}
