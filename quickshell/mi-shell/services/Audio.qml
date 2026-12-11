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

    // ── micrófono ──
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source !== null && source.audio !== null && source.audio.muted
    function toggleMic() { if (source && source.audio) source.audio.muted = !source.audio.muted; }
    // apps grabando ahora: flujos de captura (isStream y no van a una salida). Fuera cava (escucha la
    // salida para el espectro de la barra), wf-recorder (graba el sonido del escritorio, no el micro)
    // y el flujo interno de bluez de los auriculares.
    // Se recalcula con un temporizador: los datos de un nodo nuevo llegan un momento después de que
    // aparezca, y esas propiedades no avisan cuando cambian.
    function appOf(n) { return n.properties["application.name"] || n.nickname || n.name || "?"; }
    property var recorders: []
    // apps sonando ahora (flujos de reproducción), para el mezclador del centro de control
    property var streams: []
    function same(a, b) { return a.length === b.length && a.every((n, i) => n === b[i]); }
    function scan() {
        const all = Pipewire.nodes.values;
        const r = all.filter(n => n.isStream && !n.isSink
                                && !/^(cava|bluez_capture_internal|wf-recorder)/i.test(n.name || ""));
        if (!same(r, recorders)) recorders = r;
        const p = all.filter(n => n.isStream && n.isSink && n.audio !== null);
        if (!same(p, streams)) streams = p;
    }
    // icono de la app: el que declara el flujo, o el de su .desktop
    function iconOf(n) {
        const p = n.properties;
        if (p["application.icon-name"]) return p["application.icon-name"];
        const e = DesktopEntries.heuristicLookup(p["application.process.binary"] || p["application.name"] || "");
        return e ? e.icon : "";
    }
    // mandar una app a otra salida (por nombre de nodo de PipeWire)
    function moveStream(n, sinkNode) {
        Quickshell.execDetached(["sh", "-c",
            'i=$(pactl -f json list sink-inputs | jq -r --arg id "$1" \'.[] | select(.properties["object.id"] == $id) | .index\'); ' +
            '[ -n "$i" ] && pactl move-sink-input "$i" "$2"',
            "sh", String(n.id), sinkNode.name]);
    }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: root.scan() }
    Connections { target: Pipewire.nodes; function onValuesChanged() { scanSoon.restart(); } }
    Timer { id: scanSoon; interval: 250; onTriggered: root.scan() }
    readonly property string recordingApps: [...new Set(recorders.map(n => appOf(n)))].join(", ")

    function shortName(n) {
        const s = n.nickname || n.description || n.name || "?";
        return s.replace(/ (Digital )?Stereo.*$/i, "").replace(/High Definition Audio Controller/i, "HDMI");
    }
    function setVolume(v) { if (ready) { sink.audio.muted = false; sink.audio.volume = v; } }
    function toggleMute() { if (ready) sink.audio.muted = !sink.audio.muted; }
    function use(node) { Pipewire.preferredDefaultAudioSink = node; }

    // PipeWire solo rellena volumen/nombre de los nodos "seguidos"
    PwObjectTracker { objects: root.sinks.concat(root.source ? [root.source] : []).concat(root.streams) }
}
