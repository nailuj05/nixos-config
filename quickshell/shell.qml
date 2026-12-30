//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar
import qs.overlays
import qs.popouts
import qs.services

ShellRoot {
    // Lets niri keybinds drive the shell, e.g.
    //   qs ipc call shell toggle quicksettings
    IpcHandler {
        target: "shell"

        // Panels are per screen; a keybind means "on the display I am
        // currently working on".
        function toggle(panel: string): void {
            ShellState.toggle(panel, Niri.focusedOutput);
        }

        function close(): void {
            ShellState.close();
        }

        function dnd(): void {
            Notifs.dnd = !Notifs.dnd;
        }

        function clearNotifications(): void {
            Notifs.clearHistory();
        }

        // Called by the backlight keybinds right after brightnessctl runs,
        // so the OSD appears immediately instead of on the next poll.
        function brightnessChanged(): void {
            Brightness.refresh();
        }

        function inhibitIdle(): void {
            ShellState.idleInhibited = !ShellState.idleInhibited;
        }

        // Fires the lowest battery alert on demand, so the alarm can be
        // checked without running the battery down to 7%.
        function batteryAlarmTest(): void {
            BatteryAlarm.test();
        }

        function state(): string {
            return ShellState.openPanel === "" ? "closed" : ShellState.openPanel;
        }

        // Quickshell watches the QML files, but editors that save by writing
        // a temp file and renaming it over the original swap the inode out
        // from under the watcher, so edits can go unnoticed. This is the
        // reliable way to force a reload.
        function reload(): void {
            Quickshell.reload(true);
        }
    }

    // QML singletons are constructed lazily, on first property access. The
    // notification server has to own its DBus name whether or not anything
    // is currently reading from it, and the niri event stream should be
    // connected before the first frame - so both are touched here.
    QtObject {
        Component.onCompleted: {
            void Niri.connected;
            void Notifs.dnd;
            // Nothing in the bar reads BatteryAlarm, and a QML singleton that
            // is never touched is never constructed - so without this the
            // alarm would simply not exist.
            void BatteryAlarm.soundEnabled;
        }
    }

    Variants {
        model: Quickshell.screens

        delegate: Component {
            Scope {
                id: scope
                required property var modelData

                Bar { modelData: scope.modelData }
                PopoutLayer { screenData: scope.modelData }
                Toasts { screenData: scope.modelData }
                Osd { screenData: scope.modelData }
            }
        }
    }
}
