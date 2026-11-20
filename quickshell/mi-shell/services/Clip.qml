// Clip — historial del portapapeles (cliphist). Se relee al copiar algo.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    // [{ id: "123", text: "lo copiado" }, …] — lo más reciente primero
    property var entries: []

    function refresh() { list.running = true; }
    function copy(id) {
        if (!/^\d+$/.test(id)) return;
        Quickshell.execDetached(["sh", "-c", "cliphist decode " + id + " | wl-copy"]);
    }
    function remove(id) {
        if (!/^\d+$/.test(id)) return;
        Quickshell.execDetached(["sh", "-c", "cliphist list | awk -F'\\t' '$1 == " + id + "' | cliphist delete"]);
        delay.restart();
    }
    function clear() { Quickshell.execDetached(["cliphist", "wipe"]); delay.restart(); }

    Process {
        id: list
        command: ["sh", "-c", "cliphist list | head -n 60"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = text.split("\n").filter(l => l.includes("\t")).map(l => {
                    const i = l.indexOf("\t");
                    return { id: l.slice(0, i), text: l.slice(i + 1) };
                });
            }
        }
    }
    // cliphist guarda la copia un momento después: esperar un poco y releer
    Timer { id: delay; interval: 400; onTriggered: root.refresh() }
    Connections {
        target: Quickshell
        function onClipboardTextChanged() { delay.restart(); }
    }
    Component.onCompleted: refresh()
}
