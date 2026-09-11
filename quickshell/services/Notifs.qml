pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// Owns the org.freedesktop.Notifications name, replacing mako.
//
// Two views of the same data: `popups` are the transient toasts in the top
// right, `history` is everything retained for the notification centre.
Singleton {
    id: root

    readonly property alias history: server.trackedNotifications
    readonly property int count: server.trackedNotifications.values.length

    // Notification objects currently shown as toasts.
    property var popups: []

    // Persisted so a config reload does not silently un-silence you.
    PersistentProperties {
        id: persist
        reloadableId: "notifs"

        property bool dnd: false
    }

    property alias dnd: persist.dnd

    readonly property int defaultTimeoutMs: 5000

    // expiry bookkeeping: notification id -> epoch ms, parallel to `popups`
    property var _expiry: ({})

    // Notifications carry no timestamp of their own, so arrival time is
    // recorded here to drive the "3m ago" labels in the centre.
    property var _arrived: ({})

    // Bumped once a minute so age labels re-evaluate.
    property int ageTick: 0

    function ageOf(n) {
        const t = root._arrived[n.id];
        void root.ageTick;
        if (t === undefined)
            return "";
        const mins = Math.floor((Date.now() - t) / 60000);
        if (mins < 1)
            return "now";
        if (mins < 60)
            return mins + "m ago";
        const hours = Math.floor(mins / 60);
        if (hours < 24)
            return hours + "h ago";
        return Math.floor(hours / 24) + "d ago";
    }

    function dismissPopup(n) {
        root.popups = root.popups.filter(p => p !== n);
    }

    function dismiss(n) {
        root.dismissPopup(n);
        n.dismiss();
    }

    function clearPopups() {
        root.popups = [];
    }

    function clearHistory() {
        // dismiss() mutates the model, so iterate over a copy.
        const all = server.trackedNotifications.values.slice();
        for (const n of all)
            n.dismiss();
        root.popups = [];
    }

    NotificationServer {
        id: server

        // Survive a quickshell config reload without dropping notifications.
        keepOnReload: true

        actionsSupported: true
        actionIconsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyImagesSupported: true
        imageSupported: true
        // No reply field is implemented in NotifCard, so do not advertise it -
        // an app would otherwise offer a reply with nowhere to type.
        inlineReplySupported: false
        persistenceSupported: true

        onNotification: n => {
            // Without this the notification is dropped the moment this
            // handler returns.
            n.tracked = true;

            const arrived = Object.assign({}, root._arrived);
            arrived[n.id] = Date.now();
            root._arrived = arrived;

            if (root.dnd && n.urgency !== NotificationUrgency.Critical)
                return;

            // A notification that replaces an existing one should not be
            // queued twice.
            const next = root.popups.filter(p => p !== n);
            next.push(n);
            root.popups = next;

            const expiry = Object.assign({}, root._expiry);
            // Critical notifications stay until acknowledged. Otherwise honour
            // the sender's timeout, falling back to our own.
            if (n.urgency === NotificationUrgency.Critical) {
                expiry[n.id] = -1;
            } else {
                const ms = n.expireTimeout > 0 ? n.expireTimeout : root.defaultTimeoutMs;
                expiry[n.id] = Date.now() + ms;
            }
            root._expiry = expiry;

            n.closed.connect(() => root.dismissPopup(n));
        }
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: root.ageTick++
    }

    // One shared ticker rather than a Timer per notification.
    Timer {
        interval: 400
        running: root.popups.length > 0
        repeat: true
        onTriggered: {
            const now = Date.now();
            const keep = root.popups.filter(n => {
                const e = root._expiry[n.id];
                return e === undefined || e < 0 || e > now;
            });
            if (keep.length !== root.popups.length)
                root.popups = keep;
        }
    }
}
