// Launcher — Super+R: find and open apps, and a bit more:
//   text         apps (by name, initials "vsc", words, description, keywords)
//   = 2^10 · 10 usd to eur · 3 km in mi     calculator (qalc); Enter copies the result
//   (simple sums like 12*7 work by themselves, without "=")
//   > command    run it · Ctrl+Enter: in a terminal (to see its output)
//   ? text       search the web
//   / name       find files in your home (fd) · : emoji · # clipboard history
// If no app matches, it offers to search the web or run the text.
// ↑↓ / Tab / Ctrl+J·K / PgUp·PgDn to move, Enter opens, Esc or a click outside closes.
// The apps you open most come first (count kept in Quickshell's state).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import qs
import qs.components
import qs.services

PanelWindow {
    id: win
    WlrLayershell.namespace: "mi-shell-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: Ui.launcher ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 600
    implicitHeight: 480
    color: "transparent"
    visible: Ui.launcher

    // click outside = close
    HyprlandFocusGrab {
        active: Ui.launcher
        windows: [win]
        onCleared: Ui.launcher = false
    }

    // times each app was opened (.desktop id → count)
    property var uses: ({})
    FileView {
        id: usesFile
        path: Quickshell.statePath("launcher-uses.json")
        atomicWrites: true
        printErrors: false
        onLoaded: { try { win.uses = JSON.parse(text()) || {}; } catch (e) { win.uses = {}; } }
    }

    // ── what was typed ──
    readonly property string raw: search.text
    readonly property string q: raw.trim().toLowerCase()
    readonly property string mode: raw.startsWith(">") ? "run"
                                  : raw.startsWith("?") ? "web"
                                  : raw.startsWith("/") ? "files"
                                  : raw.startsWith(":") ? "emoji"
                                  : raw.startsWith("#") ? "clip"
                                  : raw.startsWith("=") ? "calc"
                                  : /^[\d\s.,+\-*\/^()%]+$/.test(q) && /\d\s*[+\-*\/^%]\s*[\d(]/.test(q) ? "calc"
                                  : "apps"
    readonly property string arg: (mode === "apps" || (mode === "calc" && !raw.startsWith("="))) ? raw.trim() : raw.slice(1).trim()

    // ── apps: simple, fast scoring ──
    function initials(s) { return s.split(/[\s\-_.]+/).filter(w => w).map(w => w[0]).join("").toLowerCase(); }
    function subseq(s, q) {                 // "vscd" ⊂ "visual studio code"
        let i = 0;
        for (const c of s) if (c === q[i] && ++i === q.length) return true;
        return false;
    }
    function score(a, q) {
        const n = a.name.toLowerCase();
        if (n.startsWith(q)) return 100;
        if (n.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 80;
        if (initials(a.name).startsWith(q)) return 70;
        if (n.includes(q)) return 60;
        if ((a.genericName || "").toLowerCase().includes(q)) return 45;
        if ((a.keywords || []).some(k => k.toLowerCase().startsWith(q))) return 40;
        if (a.id.toLowerCase().includes(q)) return 35;
        if ((a.comment || "").toLowerCase().includes(q)) return 25;
        if (q.length >= 3 && subseq(n, q)) return 15;
        return 0;
    }
    readonly property var apps: {
        if (mode !== "apps") return [];
        const all = DesktopEntries.applications.values.filter(a => !a.noDisplay);
        const u = uses;
        if (q === "")
            return all.sort((a, b) => (u[b.id] || 0) - (u[a.id] || 0) || a.name.localeCompare(b.name)).slice(0, 40);
        return all.map(a => ({ a: a, s: score(a, q) }))
                  .filter(x => x.s > 0)
                  .sort((x, y) => (y.s + Math.min(u[y.a.id] || 0, 30)) - (x.s + Math.min(u[x.a.id] || 0, 30))
                                  || x.a.name.localeCompare(y.a.name))
                  .slice(0, 40)
                  .map(x => x.a);
    }

    // ── / files: fd in your home folder (no hidden files, respects .gitignore), once you stop typing ──
    property var files: []
    property bool fdMissing: false
    Timer {
        id: fdDelay
        interval: 150
        onTriggered: {
            if (win.mode !== "files" || win.arg === "") { win.files = []; return; }
            fd.running = false;
            // through sh: if fd isn't installed, Quickshell would never report the process ending
            fd.command = ["sh", "-c", 'command -v fd >/dev/null || exit 127; exec fd -i --max-results 40 -- "$1" "$2"',
                          "sh", win.arg, Quickshell.env("HOME")];
            fd.running = true;
        }
    }
    Process {
        id: fd
        stdout: StdioCollector {
            onStreamFinished: {
                const home = Quickshell.env("HOME");
                // shortest first (the most likely), folders end in /
                win.files = text.split("\n").filter(l => l).sort((a, b) => a.length - b.length).slice(0, 40);
            }
        }
        onExited: code => { win.fdMissing = code === 127; if (code === 127) win.files = []; }
    }

    // ── : emoji (data/emoji.tsv: "emoji<TAB>name") ──
    property var emojis: []
    FileView {
        path: Quickshell.shellDir + "/data/emoji.tsv"
        onLoaded: win.emojis = text().split("\n").filter(l => l && !l.startsWith("#")).map(l => l.split("\t"))
    }
    function emojiMatches(q) {
        const words = q.toLowerCase().split(/\s+/).filter(w => w);
        return emojis.filter(e => words.every(w => e[1].includes(w)))
                     .sort((a, b) => a[1].length - b[1].length).slice(0, 40);
    }

    // ── rows shown: [{ kind: "app"|"calc"|"web"|"run"|"file"|"emoji"|"clip", app?, text, sub, … }] ──
    readonly property var rows: {
        const r = [];
        if (mode === "calc" && arg !== "")
            r.push({ kind: "calc", text: calc.result !== "" ? calc.result : "…", sub: arg });
        if (mode === "run" && arg !== "")
            r.push({ kind: "run", text: arg, sub: "RUN · CTRL+ENTER IN TERMINAL" });
        if (mode === "web" && arg !== "")
            r.push({ kind: "web", text: arg, sub: "SEARCH THE WEB" });
        if (mode === "files") {
            const home = Quickshell.env("HOME");
            for (const f of files) {
                const dir = f.endsWith("/");
                const p = dir ? f.slice(0, -1) : f;
                const i = p.lastIndexOf("/");
                r.push({ kind: "file", path: p, dir: dir, text: p.slice(i + 1) + (dir ? "/" : ""),
                         sub: p.slice(0, i).replace(home, "~") });
            }
        }
        if (mode === "emoji" && arg !== "")
            for (const e of emojiMatches(arg)) r.push({ kind: "emoji", emoji: e[0], text: e[1], sub: "" });
        if (mode === "clip")
            for (const c of Clip.entries.filter(c => !c.image && c.text.toLowerCase().includes(arg.toLowerCase())).slice(0, 40))
                r.push({ kind: "clip", id: c.id, text: c.text.replace(/\s+/g, " "), sub: "" });
        for (const a of apps) r.push({ kind: "app", app: a, text: a.name, sub: (a.genericName || "").toUpperCase() });
        if (mode === "apps" && q !== "" && apps.length === 0) {
            r.push({ kind: "web", text: raw.trim(), sub: "SEARCH THE WEB" });
            r.push({ kind: "run", text: raw.trim(), sub: "RUN AS COMMAND" });
        }
        return r;
    }
    property int sel: 0
    onSelChanged: list.positionViewAtIndex(sel, ListView.Contain)
    onRowsChanged: sel = 0
    onVisibleChanged: if (visible) { search.text = ""; search.forceActiveFocus(); }

    // ── calculator (qalc, non-blocking: waits until you stop typing for 120 ms) ──
    QtObject {
        id: calc
        property string result: ""
    }
    onArgChanged: {
        if (mode === "calc") calcDelay.restart(); else calc.result = "";
        if (mode === "files") fdDelay.restart(); else files = [];
    }
    Timer {
        id: calcDelay
        interval: 120
        onTriggered: {
            if (win.arg === "") { calc.result = ""; return; }
            qalc.command = ["sh", "-c", 'command -v qalc >/dev/null || exit 127; exec qalc -t -- "$1"', "sh", win.arg];
            qalc.running = false; qalc.running = true;
        }
    }
    Process {
        id: qalc
        stdout: StdioCollector { onStreamFinished: calc.result = text.trim().split("\n").pop() }
        onExited: code => { if (code === 127) calc.result = "qalc isn't installed: ./install.sh --only search"; }
    }

    function activate(row, inTerminal) {
        if (!row) return;
        Ui.launcher = false;
        if (row.kind === "app") {
            row.app.execute();
            const u = Object.assign({}, uses);
            u[row.app.id] = (u[row.app.id] || 0) + 1;
            uses = u;
            usesFile.setText(JSON.stringify(u));
        } else if (row.kind === "calc") {
            if (calc.result !== "") Quickshell.execDetached(["wl-copy", "--", calc.result]);
        } else if (row.kind === "web") {
            Quickshell.execDetached(["xdg-open", "https://duckduckgo.com/?q=" + encodeURIComponent(row.text)]);
        } else if (row.kind === "file") {
            // enter = open; ctrl+enter = open the folder it's in
            Quickshell.execDetached(["xdg-open", inTerminal && !row.dir ? row.path.slice(0, row.path.lastIndexOf("/")) : row.path]);
        } else if (row.kind === "emoji") {
            Quickshell.execDetached(["wl-copy", "--", row.emoji]);
        } else if (row.kind === "clip") {
            Clip.copy(row.id);
        } else if (row.kind === "run") {
            if (inTerminal) Quickshell.execDetached(["kitty", "--hold", "sh", "-c", row.text]);
            else Quickshell.execDetached(["sh", "-c", row.text]);
        }
    }
    function move(d) {
        const n = rows.length;
        if (n) sel = Math.max(0, Math.min(n - 1, sel + d));
    }

    Box {
        anchors.fill: parent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theme.pad
            spacing: Theme.gap

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 44
                color: Theme.surface
                border.width: Theme.borderWidth
                border.color: Theme.accent
                Label {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: ({ calc: "=", run: "$", web: "?", files: "/", emoji: ":", clip: "#" })[win.mode] ?? ">_"
                    color: Theme.accent
                    font.pixelSize: 15
                }
                TextInput {
                    id: search
                    anchors { left: parent.left; right: count.left; verticalCenter: parent.verticalCenter; leftMargin: 40; rightMargin: 12 }
                    color: Theme.text
                    font.family: Theme.fontMono
                    font.pixelSize: 16
                    selectionColor: Theme.accent
                    clip: true
                    Keys.onEscapePressed: { if (text !== "") text = ""; else Ui.launcher = false; }
                    Keys.onPressed: e => {
                        const ctrl = e.modifiers & Qt.ControlModifier;
                        if (e.key === Qt.Key_Down || e.key === Qt.Key_Tab || (ctrl && e.key === Qt.Key_J)) win.move(1);
                        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || (ctrl && e.key === Qt.Key_K)) win.move(-1);
                        else if (e.key === Qt.Key_PageDown) win.move(8);
                        else if (e.key === Qt.Key_PageUp) win.move(-8);
                        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) win.activate(win.rows[win.sel], ctrl);
                        else return;
                        e.accepted = true;
                    }
                }
                Label {
                    anchors.left: search.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: search.text === ""
                    text: "search apps…"
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSize
                }
                Label {
                    id: count
                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    text: win.mode === "apps" && win.q !== "" ? win.apps.length + (win.apps.length === 40 ? "+" : "") : ""
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }
            }

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: win.rows
                currentIndex: win.sel
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    required property int index
                    readonly property bool isSel: index === win.sel
                    readonly property bool big: modelData.kind === "calc"
                    width: list.width
                    height: big ? 64 : 38
                    color: isSel ? Theme.surfaceHi : "transparent"
                    Rectangle { visible: row.isSel; width: 2; height: parent.height; color: Theme.accent }

                    // icon: the app's, or a symbol for calc / web / run
                    AppIcon {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        visible: row.modelData.kind === "app"
                        size: 24
                        icon: row.modelData.kind === "app" ? row.modelData.app.icon : ""
                        fallback: row.modelData.text
                    }
                    Label {
                        x: 12
                        width: 24
                        horizontalAlignment: Text.AlignHCenter
                        anchors.verticalCenter: parent.verticalCenter
                        visible: row.modelData.kind !== "app"
                        text: ({ calc: "=", web: "󰖟", run: "$", file: row.modelData.dir ? "󰉋" : "󰈔", emoji: row.modelData.emoji, clip: "󰅍" })[row.modelData.kind] ?? "$"
                        color: Theme.accent
                        font.pixelSize: 18
                    }
                    Label {
                        x: 48
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: row.big ? -8 : 0
                        width: parent.width - 60 - (sub.visible && !row.big ? sub.width + 16 : 0)
                        text: row.modelData.text
                        font.family: row.big ? Theme.fontDot : Theme.fontMono
                        font.weight: row.big ? Font.Black : Font.Normal
                        font.pixelSize: row.big ? 26 : Theme.fontSize + 1
                        color: row.isSel || row.modelData.kind === "app" ? Theme.text : Theme.textDim
                    }
                    Label {
                        id: sub
                        visible: text !== ""
                        anchors.right: row.big ? undefined : parent.right
                        anchors.left: row.big ? parent.left : undefined
                        anchors.leftMargin: 48
                        anchors.rightMargin: 12
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: row.big ? 16 : 0
                        text: row.big ? row.modelData.sub + "   ·   ENTER COPIES" : row.modelData.sub
                        width: Math.min(implicitWidth, parent.width * (row.big ? 0.85 : 0.4))
                        color: Theme.textDim
                        font.pixelSize: Theme.fontSmall
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onPositionChanged: win.sel = row.index      // only when the mouse really moves
                        onClicked: win.activate(row.modelData, false)
                    }
                }
                Label {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    text: win.mode === "files" && win.fdMissing ? "FILE SEARCH NEEDS fd: ./install.sh --only search"
                        : win.mode === "apps" || win.arg !== "" ? "NOTHING FOUND" : "TYPE SOMETHING"
                    color: Theme.textDim
                    font.pixelSize: Theme.fontSmall
                }
            }

            // footer: shortcuts
            Label {
                Layout.fillWidth: true
                text: search.text === ""
                      ? "=  calc   >  run   ?  web   /  files   :  emoji   #  clipboard"
                      : "↑↓ move  ·  enter " + (({ emoji: "copy", clip: "copy", calc: "copy" })[win.mode] ?? "open")
                        + "  ·  esc clear"
                        + (win.mode === "run" ? "  ·  ctrl+enter in terminal" : win.mode === "files" ? "  ·  ctrl+enter open folder" : "")
                color: Theme.textDim
                font.pixelSize: Theme.fontSmall
                horizontalAlignment: Text.AlignRight
            }
        }
    }
}
