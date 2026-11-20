// Audio — salida de sonido actual (PipeWire), volumen y lista de salidas.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property bool bluetooth: sink !== null && (sink.name || "").startsWith("bluez")
    readonly property string name: sink ? shortName(sink) : "—"

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio !== null)

    function shortName(n) {
        const s = n.nickname || n.description || n.name || "?";
        return s.replace(/ (Digital )?Stereo.*$/i, "").replace(/High Definition Audio Controller/i, "HDMI");
    }
    function setVolume(v) { if (ready) { sink.audio.muted = false; sink.audio.volume = v; } }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }
    function use(node) { Pipewire.preferredDefaultAudioSink = node; }

    // PipeWire solo rellena volumen/nombre de los nodos "seguidos"
    PwObjectTracker { objects: root.sinks }
}
