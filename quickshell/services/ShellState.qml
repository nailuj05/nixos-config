pragma Singleton

import QtQuick
import Quickshell

// Cross-component UI state. Kept in one place so that opening one panel
// closes the others.
//
// Panels are tracked per screen: the popout layer is instantiated once per
// monitor, so a purely global "which panel is open" would open the same
// panel on every display at once.
Singleton {
    id: root

    // "" | "calendar" | "quicksettings" | "notifications" | "power"
    property string openPanel: ""

    // Output name the panel belongs to, e.g. "eDP-1".
    property string openScreen: ""

    function toggle(panel, screen) {
        if (root.openPanel === panel && root.openScreen === screen) {
            root.close();
            return;
        }
        root.openPanel = panel;
        root.openScreen = screen;
    }

    function close() {
        root.openPanel = "";
        root.openScreen = "";
    }

    // `screen` is optional: omit it to ask "is this panel open anywhere".
    function isOpen(panel, screen) {
        if (root.openPanel !== panel)
            return false;
        return screen === undefined || root.openScreen === screen;
    }

    // Survives a config reload, so an edit to the QML does not silently let
    // the screen start blanking again. (DND lives in Notifs, next to the
    // rest of the notification state.)
    PersistentProperties {
        id: persist
        reloadableId: "shellState"

        property bool idleInhibited: false
    }

    property alias idleInhibited: persist.idleInhibited
}
