pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// KDE Connect, driven through scripts/kdeconnect-state.
//
// Quickshell exposes no generic D-Bus client to QML, so this follows the
// same shape as Niri.qml: a helper subprocess prints JSON, and a second
// process tails a live event stream so the panel does not have to poll
// aggressively. Here the stream is `busctl monitor`, filtered down to
// signals emitted by kdeconnectd.
Singleton {
    id: root

    // False when kdeconnectd is not on the session bus, so the panel can say
    // so instead of showing an empty device list that looks like "no phones".
    property bool available: false
    property var devices: []

    // True once the first state dump has come back, so the panel can tell
    // "nothing found yet" apart from "still looking".
    property bool loaded: false

    readonly property var connected: root.devices.filter(d => d.paired && d.reachable)
    readonly property var unpaired: root.devices.filter(d => !d.paired)
    readonly property var pairRequests: root.devices.filter(d => d.pairRequestedByPeer)

    // The bar only has room for one device; the sort in the helper script
    // already puts paired and reachable ones first.
    readonly property var primary: root.connected.length > 0 ? root.connected[0] : null

    readonly property string helper: Quickshell.shellPath("scripts/kdeconnect-state")

    // ---- presentation helpers ----------------------------------------

    function deviceIcon(dev) {
        if (!dev)
            return "󰄡";
        switch (dev.type) {
        case "phone": return "󰄜";
        case "tablet": return "󰓶";
        case "laptop": return "󰌢";
        case "tv": return "󰔂";
        default: return "󰇄";
        }
    }

    // Nerd Font battery ramp, same set the internal battery uses.
    function batteryIcon(bat) {
        if (!bat)
            return "";
        if (bat.charging)
            return "󰂄";
        const steps = ["󰂎", "󰁺", "󰁻", "󰁼", "󰁽", "󰁾", "󰁿", "󰂀", "󰂁", "󰂂", "󰁹"];
        return steps[Math.min(10, Math.max(0, Math.round(bat.charge / 10)))];
    }

    // cellularNetworkStrength is 0-4 bars, not a percentage.
    function signalIcon(sig) {
        if (!sig)
            return "";
        const steps = ["󰢾", "󰢼", "󰢽", "󰢾", "󰣇"];
        return steps[Math.min(4, Math.max(0, sig.strength))];
    }

    // ---- actions -------------------------------------------------------

    function run(cmd, id, extra) {
        const argv = [root.helper, cmd];
        if (id !== undefined)
            argv.push(id);
        if (extra !== undefined)
            for (const e of extra)
                argv.push(e);
        Quickshell.execDetached(argv);
        // The daemon will emit a signal for anything that actually changed
        // state, but a nudge keeps the UI honest for the ones that do not.
        settle.restart();
    }

    function ring(id) { root.run("ring", id); }
    function ping(id) { root.run("ping", id); }
    function pair(id) { root.run("pair", id); }
    function acceptPairing(id) { root.run("accept", id); }
    function rejectPairing(id) { root.run("reject", id); }
    function unpair(id) { root.run("unpair", id); }
    function browse(id) { root.run("browse", id); }
    function unmount(id) { root.run("unmount", id); }
    function sendText(id, text) { root.run("send-text", id, [text]); }
    function sendFile(id, path) { root.run("send-file", id, [path]); }
    function rescan() { root.run("refresh"); }

    function refresh() {
        if (!state.running)
            state.running = true;
    }

    // ---- state ---------------------------------------------------------

    Process {
        id: state
        command: [root.helper]

        stdout: StdioCollector {
            onStreamFinished: {
                if (!text.trim())
                    return;
                try {
                    const d = JSON.parse(text);
                    root.available = d.available === true;
                    root.devices = d.devices || [];
                    root.loaded = true;
                } catch (e) {
                    console.warn("KdeConnect: unparsable state:", text.slice(0, 160));
                }
            }
        }
    }

    // Coalesces bursts - pairing alone emits several signals in a row.
    Timer {
        id: settle
        interval: 350
        repeat: false
        onTriggered: root.refresh()
    }

    // Slow safety net for anything that changes without a signal, and to
    // pick the daemon back up if it was restarted while the monitor was down.
    Timer {
        interval: 20000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // `busctl --json=short monitor` prints one JSON object per line, which
    // SplitParser can consume directly.
    //
    // Only *signals* are acted on. The helper's own property reads show up
    // here as method_call/method_return, and reacting to those would make
    // every refresh trigger another refresh.
    Process {
        id: monitor
        running: true
        command: ["busctl", "--user", "--json=short", "monitor", "org.kde.kdeconnect"]

        stdout: SplitParser {
            onRead: line => {
                if (!line || line.indexOf("\"signal\"") === -1)
                    return;
                let m;
                try {
                    m = JSON.parse(line);
                } catch (e) {
                    return;
                }
                if (m.type !== "signal")
                    return;
                const iface = m.interface || "";
                if (iface.indexOf("org.kde.kdeconnect") !== 0)
                    return;
                settle.restart();
            }
        }

        onExited: reconnect.start()
    }

    Timer {
        id: reconnect
        interval: 5000
        repeat: false
        onTriggered: monitor.running = true
    }
}
