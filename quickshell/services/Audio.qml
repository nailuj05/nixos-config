pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// Thin wrapper over the default pipewire sink/source so the rest of the
// shell never has to null-check its way through Pipewire.defaultAudioSink.
Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property bool ready: root.sink !== null && root.sink.audio !== null

    readonly property real volume: root.ready ? root.sink.audio.volume : 0
    readonly property bool muted: root.ready ? root.sink.audio.muted : true
    readonly property int volumePercent: Math.round(root.volume * 100)

    readonly property bool micReady: root.source !== null && root.source.audio !== null
    readonly property bool micMuted: root.micReady ? root.source.audio.muted : true

    readonly property string sinkName: root.sink
        ? (root.sink.description || root.sink.nickname || root.sink.name)
        : "No output"

    function setVolume(v) {
        if (!root.ready)
            return;
        // Above 1.0 pipewire will happily blow your ears off, so clamp.
        root.sink.audio.volume = Math.max(0, Math.min(1, v));
    }

    function toggleMute() {
        if (root.ready)
            root.sink.audio.muted = !root.sink.audio.muted;
    }

    function toggleMicMute() {
        if (root.micReady)
            root.source.audio.muted = !root.source.audio.muted;
    }

    // Pipewire objects only emit property changes while something is
    // tracking them - without this the volume never updates.
    PwObjectTracker {
        objects: [root.sink, root.source].filter(o => o !== null)
    }
}
