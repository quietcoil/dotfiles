// Agents — escritorios con un agente de Claude Code que pide atención.
// Lo rellena scripts/claude-aviso.sh (hooks de Claude Code) vía:
//   qs -c mi-shell ipc call agents mark <escritorio> waiting|done
// Al entrar en ese escritorio, la marca se borra.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    // { "3": "waiting", "5": "done" }
    property var marks: ({})

    function kind(ws) { return marks[String(ws)] || ""; }
    function mark(ws, k) {
        const m = Object.assign({}, marks);
        // "waiting" pesa más que "done": no lo pisa
        if (!(m[ws] === "waiting" && k === "done")) m[ws] = k;
        marks = m;
    }
    function clear(ws) {
        if (!(String(ws) in marks)) return;
        const m = Object.assign({}, marks);
        delete m[String(ws)];
        marks = m;
    }

    IpcHandler {
        target: "agents"
        function mark(ws: string, kind: string): void {
            const f = Hyprland.focusedWorkspace;
            if (f && String(f.id) === ws) return;          // ya estás ahí
            root.mark(ws, kind === "waiting" ? "waiting" : "done");
        }
        function clear(ws: string): void { root.clear(ws); }
    }
    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            if (Hyprland.focusedWorkspace) root.clear(Hyprland.focusedWorkspace.id);
        }
    }
}
