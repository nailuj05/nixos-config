pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Quickshell ships first-class modules for Hyprland and i3/sway, but nothing
// for niri. niri exposes the same information over its own socket, so this
// singleton tails `niri msg --json event-stream` and reshapes the events into
// plain QML properties the bar can bind to.
//
// Event names and payload shapes here were taken from the live niri 26.04
// stream, not from documentation.
Singleton {
    id: root

    // Workspaces across all outputs, sorted by niri's per-output index.
    property var workspaces: []
    property int focusedWorkspaceId: -1

    // Focused window, flattened for convenience.
    property string windowTitle: ""
    property string windowAppId: ""

    property bool overviewOpen: false
    // False while the event stream is down, so the bar can show it is stale
    // rather than silently displaying frozen state.
    property bool connected: false

    // Output holding the focused workspace, so per-screen surfaces (toasts,
    // OSD) can show on the display you are actually looking at.
    readonly property string focusedOutput: {
        const w = root.workspaces.find(ws => ws.is_focused);
        return w ? w.output : "";
    }

    // id -> window object, kept because WindowFocusChanged only sends an id.
    property var _windows: ({})
    property var _focusedWindowId: null

    // ---- actions -----------------------------------------------------

    function focusWorkspace(idx) {
        Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(idx)]);
    }

    // Columns are 1-based in niri's pos_in_scrolling_layout.
    function focusColumn(col) {
        Quickshell.execDetached(["niri", "msg", "action", "focus-column", String(col)]);
    }

    function toggleOverview() {
        Quickshell.execDetached(["niri", "msg", "action", "toggle-overview"]);
    }

    // Workspaces belonging to one output, for a bar instance on that screen.
    function workspacesFor(outputName) {
        if (!outputName)
            return root.workspaces;
        return root.workspaces.filter(w => w.output === outputName);
    }

    // Columns of one workspace, derived from the window map: niri has no
    // column objects in its IPC, only each window's position in the scrolling
    // layout. Floating windows sit outside the strip and are left out.
    // activeWindowId lets a workspace that is not the focused one still mark
    // its last-used column (the focused window lives on another output).
    function columnsFor(wsId, activeWindowId) {
        const cols = {};
        for (const id in root._windows) {
            const w = root._windows[id];
            if (w.workspace_id !== wsId || w.is_floating)
                continue;
            const pos = w.layout && w.layout.pos_in_scrolling_layout;
            if (!pos)
                continue;
            const col = pos[0];
            const entry = cols[col] || (cols[col] = {
                col: col,
                windows: 0,
                focused: false,
                active: false,
                urgent: false
            });
            entry.windows++;
            if (w.id === root._focusedWindowId)
                entry.focused = true;
            if (w.id === activeWindowId)
                entry.active = true;
            if (w.is_urgent)
                entry.urgent = true;
        }
        return Object.keys(cols).map(k => cols[k]).sort((a, b) => a.col - b.col);
    }

    // ---- event handling ----------------------------------------------

    function _syncFocusedWindow() {
        const w = root._focusedWindowId === null
            ? null
            : root._windows[root._focusedWindowId];
        root.windowTitle = w && w.title ? w.title : "";
        root.windowAppId = w && w.app_id ? w.app_id : "";
    }

    function _sorted(list) {
        return list.slice().sort((a, b) => a.idx - b.idx);
    }

    // Replace one workspace in the list, producing a new array so QML sees
    // the change (mutating in place would not re-notify).
    function _patchWorkspace(id, patch) {
        const list = root.workspaces.slice();
        const i = list.findIndex(w => w.id === id);
        if (i < 0)
            return;
        list[i] = Object.assign({}, list[i], patch);
        root.workspaces = list;
    }

    // Same copy-on-write dance as _patchWorkspace, for windows.
    function _patchWindow(id, patch) {
        const w = root._windows[id];
        if (!w)
            return;
        const map = Object.assign({}, root._windows);
        map[id] = Object.assign({}, w, patch);
        root._windows = map;
    }

    function _handleEvent(name, d) {
        switch (name) {
        case "WorkspacesChanged": {
            root.workspaces = root._sorted(d.workspaces);
            const f = d.workspaces.find(w => w.is_focused);
            root.focusedWorkspaceId = f ? f.id : -1;
            break;
        }

        case "WorkspaceActivated": {
            // niri sends only the newly active workspace, so the previously
            // active one on the same output has to be cleared by hand.
            const list = root.workspaces.slice();
            const target = list.find(w => w.id === d.id);
            if (!target)
                break;
            for (let i = 0; i < list.length; i++) {
                const w = list[i];
                if (w.output !== target.output)
                    continue;
                list[i] = Object.assign({}, w, {
                    is_active: w.id === d.id,
                    is_focused: d.focused ? (w.id === d.id) : w.is_focused
                });
            }
            root.workspaces = list;
            if (d.focused)
                root.focusedWorkspaceId = d.id;
            break;
        }

        case "WorkspaceActiveWindowChanged":
            root._patchWorkspace(d.workspace_id, { active_window_id: d.active_window_id });
            break;

        case "WorkspaceUrgencyChanged":
            root._patchWorkspace(d.id, { is_urgent: d.urgent });
            break;

        case "WindowsChanged": {
            const map = {};
            let focused = null;
            for (const w of d.windows) {
                map[w.id] = w;
                if (w.is_focused)
                    focused = w.id;
            }
            root._windows = map;
            root._focusedWindowId = focused;
            root._syncFocusedWindow();
            break;
        }

        case "WindowOpenedOrChanged": {
            const w = d.window;
            const map = Object.assign({}, root._windows);
            map[w.id] = w;
            root._windows = map;
            if (w.is_focused)
                root._focusedWindowId = w.id;
            root._syncFocusedWindow();
            break;
        }

        case "WindowClosed": {
            const map = Object.assign({}, root._windows);
            delete map[d.id];
            root._windows = map;
            if (root._focusedWindowId === d.id)
                root._focusedWindowId = null;
            root._syncFocusedWindow();
            break;
        }

        case "WindowLayoutsChanged": {
            // d.changes is a list of [window id, layout] pairs; niri sends it
            // whenever columns are added, moved or resized.
            const map = Object.assign({}, root._windows);
            for (const [id, layout] of d.changes) {
                if (map[id])
                    map[id] = Object.assign({}, map[id], { layout: layout });
            }
            root._windows = map;
            break;
        }

        case "WindowUrgencyChanged":
            root._patchWindow(d.id, { is_urgent: d.urgent });
            break;

        case "WindowFocusChanged":
            // d.id is null when focus lands on an empty workspace.
            root._focusedWindowId = d.id === undefined ? null : d.id;
            root._syncFocusedWindow();
            break;

        case "OverviewOpenedOrClosed":
            root.overviewOpen = d.is_open;
            break;

        // KeyboardLayoutsChanged / ConfigLoaded / CastsChanged /
        // WindowFocusTimestampChanged are streamed too but nothing here
        // needs them.
        default:
            break;
        }
    }

    function _handleLine(line) {
        if (!line || !line.trim())
            return;
        let ev;
        try {
            ev = JSON.parse(line);
        } catch (e) {
            console.warn("Niri: unparsable event:", line.slice(0, 120));
            return;
        }
        for (const name in ev)
            root._handleEvent(name, ev[name]);
    }

    Process {
        id: stream
        running: true
        command: ["niri", "msg", "--json", "event-stream"]

        stdout: SplitParser {
            onRead: line => root._handleLine(line)
        }

        onStarted: root.connected = true

        onExited: {
            root.connected = false;
            // niri restarting (or a config reload killing the socket) should
            // not permanently blank the bar.
            reconnect.start();
        }
    }

    Timer {
        id: reconnect
        interval: 2000
        repeat: false
        onTriggered: stream.running = true
    }
}
