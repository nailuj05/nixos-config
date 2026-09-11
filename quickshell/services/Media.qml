pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// Picks one "current" MPRIS player out of however many are running.
Singleton {
    id: root

    readonly property var players: Mpris.players ? Mpris.players.values : []

    // Whatever is actually playing wins; otherwise fall back to the first
    // player so a paused track still shows up.
    readonly property var player: root.players.find(p => p.isPlaying) || root.players[0] || null

    readonly property bool active: root.player !== null
    readonly property bool playing: root.player ? root.player.isPlaying : false

    readonly property string title: root.player && root.player.trackTitle ? root.player.trackTitle : ""
    readonly property string artist: root.player && root.player.trackArtist ? root.player.trackArtist : ""
    readonly property string album: root.player && root.player.trackAlbum ? root.player.trackAlbum : ""
    readonly property string artUrl: root.player && root.player.trackArtUrl ? root.player.trackArtUrl : ""
    readonly property string identity: root.player && root.player.identity ? root.player.identity : ""

    readonly property bool canNext: root.player ? root.player.canGoNext : false
    readonly property bool canPrev: root.player ? root.player.canGoPrevious : false
    readonly property bool canToggle: root.player ? root.player.canTogglePlaying : false

    readonly property string label: root.title === ""
        ? root.identity
        : root.artist === "" ? root.title : root.artist + " - " + root.title

    function playPause() {
        if (root.player && root.player.canTogglePlaying)
            root.player.togglePlaying();
    }

    function next() {
        if (root.player && root.player.canGoNext)
            root.player.next();
    }

    function previous() {
        if (root.player && root.player.canGoPrevious)
            root.player.previous();
    }
}
