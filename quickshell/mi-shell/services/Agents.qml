// Agents — Claude Code agents asking for attention.
// Filled in by scripts/claude-notify.sh (Claude Code hooks) through:
//   qs -c mi-shell ipc call agents mark <workspace> waiting|done <window>
// <workspace> is Hyprland's name for it: "3", "5" (the dev one)…
// A window's mark is cleared when it's focused; a workspace's, when you enter it.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    property var marks: ({})     // workspace -> "waiting" | "done"
    property var windows: ({})   // window address (without 0x) -> "waiting" | "done"

    function kind(ws) { return marks[String(ws)] || ""; }
    function windowKind(addr) { return windows[String(addr)] || ""; }

    function _set(obj, key, k) {
        const m = Object.assign({}, obj);
        if (!(m[key] === "waiting" && k === "done")) m[key] = k;   // "done" never overwrites "waiting"
        return m;
    }
    function _del(obj, key) {
        if (!(key in obj)) return obj;
        const m = Object.assign({}, obj);
        delete m[key];
        return m;
    }
    function clear(ws) { marks = _del(marks, String(ws)); }
    function clearWindow(addr) { windows = _del(windows, String(addr)); }

    IpcHandler {
        target: "agents"
        function mark(ws: string, kind: string, addr: string): void {
            const k = kind === "waiting" ? "waiting" : "done";
            const a = addr.replace(/^0x/, "");
            const act = Hyprland.activeToplevel;
            if (act && act.address === a) return;                     // you're already looking at it
            if (a !== "") root.windows = root._set(root.windows, a, k);
            const f = Hyprland.focusedWorkspace;
            if (!(f && f.name === ws) || ws.startsWith("special:")) root.marks = root._set(root.marks, ws, k);
        }
        function clear(ws: string): void { root.clear(ws); }
    }
    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            if (Hyprland.focusedWorkspace) root.clear(Hyprland.focusedWorkspace.name);
        }
        function onActiveToplevelChanged() {
            const t = Hyprland.activeToplevel;
            if (!t) return;
            root.clearWindow(t.address);
            if (t.workspace) root.clear(t.workspace.name);          // the code workspace too
        }
    }
}
