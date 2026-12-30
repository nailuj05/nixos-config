//@ pragma UseQApplication

import QtQuick
import Quickshell
import Quickshell.Io
import qs.bar
import qs.overlays
import qs.popouts
import qs.services

ShellRoot {
    // Lets niri keybinds drive the shell: qs ipc call shell <fn> [args]
    IpcHandler {
        target: "shell"

        // Panels are per screen; a keybind means the focused display.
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

        // Called by the backlight keybinds so the OSD does not wait for a poll.
        function brightnessChanged(): void {
            Brightness.refresh();
        }

        function inhibitIdle(): void {
            ShellState.idleInhibited = !ShellState.idleInhibited;
        }

        function batteryAlarmTest(): void {
            BatteryAlarm.test();
        }

        function state(): string {
            return ShellState.openPanel === "" ? "closed" : ShellState.openPanel;
        }

        // Editors that save by rename swap the inode out from under
        // Quickshell's file watcher, so edits can go unnoticed.
        function reload(): void {
            Quickshell.reload(true);
        }
    }

    // Singletons are constructed lazily, on first property access; these
    // have to exist whether or not any UI is reading them.
    QtObject {
        Component.onCompleted: {
            void Niri.connected;
            void Notifs.dnd;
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
