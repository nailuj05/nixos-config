pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Warns when the battery runs down. Nothing on this machine did that before:
// UPower is set to HybridSleep at PercentageCritical=5 (/etc/UPower/UPower.conf),
// but it fires that silently, so the first sign of trouble was the laptop
// going to sleep.
//
// Alerts go out through notify-send rather than being injected into Notifs
// directly. That looks like a detour, but Notifs owns org.freedesktop.Notifications
// for this session, so the notification lands back in our own server and renders
// as an ordinary toast - which means it gets the NotifCard styling, the history
// entry in the notification centre, and the critical-urgency handling (pinned
// until acknowledged, shown even under DND) for free.
Singleton {
    id: root

    // Descending. `pct` is the level at or below which the alert fires.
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
            // Last warning with time to act: UPower hybrid-sleeps at 5%.
            pct: 7,
            urgency: "critical",
            title: "Battery almost empty",
            sound: "alarm-clock-elapsed"
        }
    ]

    property bool soundEnabled: true

    readonly property string soundDir: "/run/current-system/sw/share/sounds/freedesktop/stereo"

    // How far the charge has to climb back up before an already-fired
    // threshold re-arms. Without this, a battery hovering on the boundary
    // (20 -> 21 -> 20) would alert over and over.
    readonly property int rearmMargin: 5

    // The threshold most recently alerted on, or 0 for "none pending".
    // Persisted so that reloading the config - which reruns this singleton
    // from scratch - does not re-announce a level you already dismissed.
    PersistentProperties {
        id: persist
        reloadableId: "batteryAlarm"

        property int firedPct: 0
    }

    // `urgency` is the alerting level's, and decides whether DND applies.
    function _play(name: string, urgency: string): void {
        if (!root.soundEnabled)
            return;

        // Keep the sound in step with whether a toast is actually shown.
        // Notifs drops non-critical notifications under DND, so playing a
        // sound for one would beep at you with nothing on screen to explain
        // it. The two real alarms are critical, bypass DND there, and so
        // stay audible here too - being unmissable is the whole point of
        // them. Only the advisory 20% alert is silenced along with its toast.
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
            // Critical toasts are pinned by Notifs regardless; this keeps the
            // intent explicit for anything else that might read it.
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

        // On the charger, nothing is wrong and everything re-arms.
        if (Battery.charging || Battery.full) {
            persist.firedPct = 0;
            return;
        }

        const pct = Battery.percent;

        // Charge recovered well above the last alert (or UPower reported
        // nonsense for a moment) - treat the alarm as reset.
        if (persist.firedPct > 0 && pct > persist.firedPct + root.rearmMargin)
            persist.firedPct = 0;

        // Most severe threshold the current charge has reached. Dropping
        // several levels between UPower updates should alert once, at the
        // lowest level reached, not once per level skipped.
        let hit = null;
        for (const level of root.thresholds) {
            if (pct <= level.pct)
                hit = level;
        }

        if (!hit)
            return;

        // Already announced this level, or a worse one.
        if (persist.firedPct !== 0 && hit.pct >= persist.firedPct)
            return;

        persist.firedPct = hit.pct;
        root._alert(hit);
    }

    // Lets a keybind or `qs ipc call shell batteryAlarmTest` fire the most
    // severe alert without having to actually flatten the battery.
    function test(): void {
        root._alert(root.thresholds[root.thresholds.length - 1]);
    }

    Process {
        id: notify
    }

    Process {
        id: sound
    }

    // UPower pushes these over DBus, so this is event-driven rather than polled.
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

        // UPower's display device resolves slightly after startup, so the
        // first meaningful check usually happens here.
        function onAvailableChanged(): void {
            root.check();
        }
    }

    Component.onCompleted: root.check()
}
