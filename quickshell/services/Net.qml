pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Networking

// Flattens Quickshell.Networking's device/network object tree into the few
// values the bar and quick settings actually bind to.
Singleton {
    id: root

    readonly property var devices: Networking.devices ? Networking.devices.values : []

    readonly property var wifiDevice: root.devices.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wiredDevice: root.devices.find(d => d.type === DeviceType.Wired) || null

    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiAvailable: root.wifiDevice !== null && Networking.wifiHardwareEnabled

    readonly property bool ethernetUp: root.wiredDevice ? root.wiredDevice.connected : false

    // All visible access points, strongest first, deduplicated by SSID.
    readonly property var wifiNetworks: {
        if (!root.wifiDevice || !root.wifiDevice.networks)
            return [];
        const seen = {};
        const out = [];
        for (const n of root.wifiDevice.networks.values) {
            if (!n.name)
                continue;
            // Multiple APs broadcasting one SSID should appear once, at their
            // best signal.
            const prev = seen[n.name];
            if (prev !== undefined) {
                if (n.signalStrength > out[prev].signalStrength)
                    out[prev] = n;
                continue;
            }
            seen[n.name] = out.length;
            out.push(n);
        }
        return out.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            return b.signalStrength - a.signalStrength;
        });
    }

    readonly property var activeWifi: root.wifiNetworks.find(n => n.connected) || null
    readonly property string ssid: root.activeWifi ? root.activeWifi.name : ""

    // NetworkDevice.signalStrength is a 0..1 fraction, not a percentage.
    readonly property real signalStrength: root.activeWifi ? root.activeWifi.signalStrength : 0
    readonly property int signalPercent: Math.round(root.signalStrength * 100)

    readonly property bool online: root.ethernetUp || root.activeWifi !== null

    readonly property string label: root.ethernetUp
        ? "Ethernet"
        : root.activeWifi ? root.ssid : (root.wifiEnabled ? "Not connected" : "Wi-Fi off")

    // nf-md wifi strength ramp, plus the "off" and "wired" glyphs.
    readonly property string icon: {
        if (root.ethernetUp)
            return "󰈀";
        if (!root.wifiEnabled)
            return "󰤭";
        if (!root.activeWifi)
            return "󰤯";
        const s = root.signalPercent;
        if (s >= 75) return "󰤨";
        if (s >= 50) return "󰤥";
        if (s >= 25) return "󰤢";
        return "󰤟";
    }

    function setWifiEnabled(on) {
        Networking.wifiEnabled = on;
    }

    function setScanning(on) {
        if (root.wifiDevice)
            root.wifiDevice.scannerEnabled = on;
    }
}
