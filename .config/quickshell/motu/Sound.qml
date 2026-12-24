pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property var sinks: devices(true)
    readonly property var sources: devices(false)

    function devices(isSink) {
        return Pipewire.nodes.values.filter(n => n.audio && !n.isStream && n.isSink === isSink);
    }
    function name(node) {
        return node ? node.description || node.nickname || node.name : "No device";
    }
    function select(node) {
        if (node.isSink) Pipewire.preferredDefaultAudioSink = node;
        else Pipewire.preferredDefaultAudioSource = node;
    }

    function toggleMute(node) {
        if (node?.audio) node.audio.muted = !node.audio.muted;
    }

    // Volume and mute are only available for tracked nodes
    PwObjectTracker {
        objects: [...sinks, ...sources]
    }
}
