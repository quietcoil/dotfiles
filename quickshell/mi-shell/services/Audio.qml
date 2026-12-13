// Audio — current sound output (PipeWire), volume and the list of outputs.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool ready: sink !== null && sink.audio !== null
    readonly property real volume: ready ? sink.audio.volume : 0
    readonly property bool muted: ready ? sink.audio.muted : false
    readonly property bool bluetooth: sink !== null && (sink.name || "").startsWith("bluez")
    readonly property string name: sink ? shortName(sink) : "—"

    // battery of the Bluetooth output (headphones), from UPower. They are matched by the address:
    // PipeWire calls the output "bluez_output.58_18_62_79_47_70.1" and UPower ".../dev_58_18_62_79_47_70".
    // -1 = no battery (not Bluetooth, or the device doesn't report it).
    readonly property string btAddr: bluetooth ? ((sink.name.match(/^bluez_output\.([0-9A-Fa-f_]+)/) || [])[1] || "") : ""
    readonly property var btDevice: btAddr === "" ? null
        : (UPower.devices.values.find(d => (d.nativePath || "").endsWith("dev_" + btAddr)) ?? null)
    readonly property int btBattery: !btDevice ? -1
        : Math.round(btDevice.percentage <= 1 ? btDevice.percentage * 100 : btDevice.percentage)
    readonly property bool btCharging: btDevice !== null && (btDevice.state === UPowerDeviceState.Charging
        || btDevice.state === UPowerDeviceState.FullyCharged || btDevice.state === UPowerDeviceState.PendingCharge)

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio !== null)

    // ── microphone ──
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool micMuted: source !== null && source.audio !== null && source.audio.muted
    function toggleMic() { if (source && source.audio) source.audio.muted = !source.audio.muted; }
    // apps recording right now: capture streams (isStream and not going to an output). Leaves out cava
    // (it listens to the output for the bar's spectrum), wf-recorder (records desktop audio, not the
    // mic) and the headphones' internal bluez stream.
    // Recomputed on a timer: a new node's data arrives a moment after the node appears, and those
    // properties don't notify when they change.
    function appOf(n) { return n.properties["application.name"] || n.nickname || n.name || "?"; }
    property var recorders: []
    // apps playing right now (playback streams), for the control center's mixer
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
    // the app's icon: the one the stream declares, or the one in its .desktop file
    function iconOf(n) {
        const p = n.properties;
        if (p["application.icon-name"]) return p["application.icon-name"];
        const e = DesktopEntries.heuristicLookup(p["application.process.binary"] || p["application.name"] || "");
        return e ? e.icon : "";
    }
    // send an app to another output (by PipeWire node name)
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

    // PipeWire only fills in volume/name for "tracked" nodes
    PwObjectTracker { objects: root.sinks.concat(root.source ? [root.source] : []).concat(root.streams) }
}
