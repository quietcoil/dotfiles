// Clip — clipboard history (cliphist). Re-read whenever something is copied.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    // [{ id: "123", text: "what was copied", image: bool }, …] — newest first
    property var entries: []
    property string query: ""
    readonly property var shown: {
        const q = query.trim().toLowerCase();
        return q === "" ? entries : entries.filter(e => !e.image && e.text.toLowerCase().includes(q));
    }
    // thumbnails: images are decoded once to $XDG_RUNTIME_DIR/mi-shell-clip/<id>.png
    readonly property string thumbDir: Quickshell.env("XDG_RUNTIME_DIR") + "/mi-shell-clip"
    property int thumbsVersion: 0          // goes up when there are new thumbnails (to reload the Images)
    function thumb(id) { return "file://" + thumbDir + "/" + id + ".png?v=" + thumbsVersion; }   // ?v= forces a reload when the thumbnail arrives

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
                    const t = l.slice(i + 1);
                    return { id: l.slice(0, i), text: t, image: /^\[\[ binary data .* (png|jpe?g|webp|bmp|gif) /.test(t) };
                });
                const ids = root.entries.filter(e => e.image).map(e => e.id);
                if (ids.length) {
                    thumbs.command = ["sh", "-c", 'mkdir -p "$1"; d="$1"; shift; for id; do [ -s "$d/$id.png" ] || cliphist decode "$id" > "$d/$id.png"; done',
                                      "sh", root.thumbDir].concat(ids);
                    thumbs.running = true;
                }
            }
        }
    }
    Process { id: thumbs; onExited: root.thumbsVersion++ }

    // cliphist stores the copy a moment later: wait a little, then re-read
    Timer { id: delay; interval: 400; onTriggered: root.refresh() }
    Connections {
        target: Quickshell
        function onClipboardTextChanged() { delay.restart(); }
    }
    Component.onCompleted: refresh()
}
