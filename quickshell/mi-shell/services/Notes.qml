// Notes — the notes vault: a folder (Config.notesDir) with one .md file per note.
// Obsidian-compatible: plain files, no database.
// Delete = move to the trash (gio trash): nothing is ever lost.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    // [{ name: "ideas", mtime: 1732190000 }]  newest first
    property var list: []
    property string current: ""                 // name of the open note (without .md)
    property string query: ""                   // search: name or content
    property var hits: []                       // notes whose content contains query

    readonly property string dir: Config.notesDir
    function path(name) { return dir + "/" + name + ".md"; }

    readonly property var shown: {
        const q = query.trim().toLowerCase();
        if (q === "") return list;
        return list.filter(n => n.name.toLowerCase().includes(q) || hits.includes(n.name));
    }

    function refresh() { ls.running = false; ls.running = true; }
    onQueryChanged: {
        if (query.trim() === "") { hits = []; return; }
        grep.command = ["grep", "-ril", "--include=*.md", "--", query.trim(), dir];
        grep.running = false; grep.running = true;
    }

    // a valid file name: no / and no leading dots
    function clean(name) { return name.replace(/[\/\\]/g, "-").replace(/^\.+/, "").replace(/\.md$/i, "").trim(); }
    function free(base) {
        let n = base, i = 2;
        while (list.some(x => x.name.toLowerCase() === n.toLowerCase())) n = base + " " + i++;
        return n;
    }

    // new note (named after the search text, if there is one)
    function create(name) {
        const n = free(clean(name || "") || Qt.formatDateTime(new Date(), "yyyy-MM-dd"));
        run(["touch", path(n)]);
        list = [{ name: n, mtime: Date.now() / 1000 }].concat(list);
        current = n;
        query = "";
    }
    function rename(from, to) {
        to = clean(to);
        if (to === "" || to === from) return;
        to = free(to);
        run(["mv", "-n", path(from), path(to)]);
        list = list.map(x => x.name === from ? { name: to, mtime: x.mtime } : x);
        if (current === from) current = to;
    }
    function trash(name) {
        run(["gio", "trash", path(name)]);
        list = list.filter(x => x.name !== name);
        if (current === name) current = list.length ? list[0].name : "";
    }
    function open(name) { current = name; }

    // one-off commands, one after another
    property var queue: []
    function run(cmd) { queue = queue.concat([cmd]); if (!job.running) next(); }
    function next() {
        if (queue.length === 0) { refresh(); return; }
        job.command = queue[0]; queue = queue.slice(1); job.running = true;
    }
    Process { id: job; onExited: root.next() }

    // list: "mtime<TAB>name", newest first
    Process {
        id: ls
        command: ["sh", "-c", 'mkdir -p "$1" && cd "$1" && for f in *.md; do [ -f "$f" ] && printf "%s\\t%s\\n" "$(stat -c %Y "$f")" "${f%.md}"; done | sort -rn', "sh", root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                root.list = text.split("\n").filter(l => l.includes("\t")).map(l => {
                    const i = l.indexOf("\t");
                    return { name: l.slice(i + 1), mtime: parseInt(l.slice(0, i)) };
                });
                if (root.current === "" || !root.list.some(x => x.name === root.current))
                    root.current = root.list.length ? root.list[0].name : "";
                if (root.list.length === 0) root.create("notes");
            }
        }
    }
    Process {
        id: grep
        stdout: StdioCollector {
            onStreamFinished: root.hits = text.split("\n").filter(l => l !== "")
                                              .map(l => l.slice(l.lastIndexOf("/") + 1).replace(/\.md$/, ""))
        }
    }

    Component.onCompleted: refresh()
}
