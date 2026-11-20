// Agents — agentes de Claude Code que piden atención.
// Lo rellena scripts/claude-aviso.sh (hooks de Claude Code) vía:
//   qs -c mi-shell ipc call agents mark <escritorio> waiting|done <ventana>
// <escritorio> es el nombre de Hyprland: "3", o "special:code" para el espacio de código.
// La marca de la ventana se borra al enfocarla; la del escritorio, al entrar en él.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

Singleton {
    id: root
    property var marks: ({})     // escritorio -> "waiting" | "done"
    property var windows: ({})   // dirección de ventana (sin 0x) -> "waiting" | "done"

    function kind(ws) { return marks[String(ws)] || ""; }
    function windowKind(addr) { return windows[String(addr)] || ""; }

    function _set(obj, key, k) {
        const m = Object.assign({}, obj);
        if (!(m[key] === "waiting" && k === "done")) m[key] = k;   // "waiting" no se pisa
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
            if (act && act.address === a) return;                     // ya la estás mirando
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
            if (t.workspace) root.clear(t.workspace.name);          // también el espacio de código
        }
    }
}
