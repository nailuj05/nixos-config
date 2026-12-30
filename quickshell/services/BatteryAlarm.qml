pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Low-battery alerts. Sent via notify-send so they land back in our own
// notification server and render as ordinary toasts. See README.
Singleton {
    id: root

    // Descending; `pct` is the level at or below which the alert fires.
    readonly property var thresholds: [
        {
            pct: 20,
            urgency: "normal",
            title: "Battery low",
            sound: "dialog-warning"
        },
        {
            pct: 10,
            urgency: "critical",
            title: "Battery critically low",
            sound: "alarm-clock-elapsed"
        },
        {
            // UPower hybrid-sleeps at 5%.
            pct: 7,
            urgency: "critical",
            title: "Battery almost empty",
            sound: "alarm-clock-elapsed"
        }
    ]

    property bool soundEnabled: true

    readonly property string soundDir: "/run/current-system/sw/share/sounds/freedesktop/stereo"

    // Stops a battery hovering on a boundary from alerting repeatedly.
    readonly property int rearmMargin: 5

    // Last level alerted on, 0 for none. Persisted so a config reload does
    // not re-announce a level already dismissed.
    PersistentProperties {
        id: persist
        reloadableId: "batteryAlarm"

        property int firedPct: 0
    }

    function _play(name: string, urgency: string): void {
        if (!root.soundEnabled)
            return;

        // Keep the sound in step with whether a toast is shown at all.
        if (Notifs.dnd && urgency !== "critical")
            return;
        sound.command = ["pw-play", root.soundDir + "/" + name + ".oga"];
        sound.running = true;
    }

    function _alert(level): void {
        const time = Battery.timeRemaining;
        const body = time !== ""
            ? Battery.percent + "% remaining, about " + time + " left."
            : Battery.percent + "% remaining.";

        notify.command = [
            "notify-send",
            "--app-name", "Battery",
            "--urgency", level.urgency,
            // No --icon on purpose: no icon theme installed here ships a
            // battery icon, so naming one only produces a "could not load
            // icon" warning. With none set, NotifCard falls back to its own
            // critical glyph, which is what an alarm should look like anyway.
            "--expire-time", level.urgency === "critical" ? "0" : "10000",
            level.title,
            body
        ];
        notify.running = true;

        root._play(level.sound, level.urgency);
    }

    function check(): void {
        if (!Battery.available)
            return;

        if (Battery.charging || Battery.full) {
            persist.firedPct = 0;
            return;
        }

        const pct = Battery.percent;

        // Recovered well above the last alert: re-arm.
        if (persist.firedPct > 0 && pct > persist.firedPct + root.rearmMargin)
            persist.firedPct = 0;

        // Most severe level reached: dropping several at once alerts once.
        let hit = null;
        for (const level of root.thresholds) {
            if (pct <= level.pct)
                hit = level;
        }

        if (!hit)
            return;

        if (persist.firedPct !== 0 && hit.pct >= persist.firedPct)
            return;

        persist.firedPct = hit.pct;
        root._alert(hit);
    }

    // `qs ipc call shell batteryAlarmTest` - drives the real code path, and
    // lets go again so the display returns to the actual charge.
    function test(): void {
        Battery.preview = root.thresholds[root.thresholds.length - 1].pct;
        previewReset.restart();
    }

    Timer {
        id: previewReset
        interval: 10000
        onTriggered: Battery.preview = -1
    }

    Process {
        id: notify
    }

    Process {
        id: sound
    }

    Connections {
        target: Battery

        function onPercentChanged(): void {
            root.check();
        }

        function onChargingChanged(): void {
            root.check();
        }

        function onFullChanged(): void {
            root.check();
        }

        // Resolves slightly after startup, so this is usually the first check.
        function onAvailableChanged(): void {
            root.check();
        }
    }

    Component.onCompleted: root.check()
}
