pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Backlight control. Reads straight out of sysfs and writes through
// brightnessctl, which knows how to fall back to logind when the sysfs
// file is not group-writable.
Singleton {
    id: root

    property string device: ""
    property int maxValue: 0
    property int rawValue: 0
    readonly property bool ready: root.device !== "" && root.maxValue > 0
    readonly property int percent: root.ready
        ? Math.round(root.rawValue / root.maxValue * 100)
        : 0

    function set(pct) {
        const p = Math.round(Math.max(1, Math.min(100, pct)));
        // Update immediately so the slider tracks the pointer instead of
        // waiting a poll interval for sysfs to catch up.
        if (root.ready)
            root.rawValue = Math.round(p / 100 * root.maxValue);
        Quickshell.execDetached(["brightnessctl", "-m", "set", p + "%"]);
    }

    function adjust(deltaPct) {
        root.set(root.percent + deltaPct);
    }

    // Force an immediate re-read. The backlight keys run brightnessctl
    // directly (so they keep working with the shell down), which this
    // process cannot observe any other way - sysfs does not raise inotify
    // events, so the fallback is the slow poll below.
    function refresh() {
        sysfs.reload();
    }

    // `brightnessctl -m` prints: device,class,current,percent%,max
    Process {
        id: probe
        running: true
        command: ["brightnessctl", "-m"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = text.trim().split("\n")[0].split(",");
                if (parts.length < 5) {
                    console.warn("Brightness: unexpected brightnessctl output:", text);
                    return;
                }
                root.device = parts[0];
                root.maxValue = parseInt(parts[4]);
                root.rawValue = parseInt(parts[2]);
            }
        }
    }

    FileView {
        id: sysfs
        path: root.device ? "/sys/class/backlight/" + root.device + "/brightness" : ""
        // sysfs attributes do not reliably raise inotify events, so this is
        // polled below rather than watched.
        watchChanges: false
        printErrors: false
        onLoaded: {
            const v = parseInt(text().trim());
            if (!isNaN(v))
                root.rawValue = v;
        }
    }

    // Safety net for brightness changed by anything that does not call
    // refresh() - a slow poll, since sysfs cannot be watched.
    Timer {
        interval: 1500
        running: root.ready
        repeat: true
        onTriggered: sysfs.reload()
    }
}
