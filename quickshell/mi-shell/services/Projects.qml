// Projects — tus proyectos (Config.projectsDir) y cómo abrirlos en el espacio de código.
// Las ventanas que se abren desde aquí llevan la clase "code-…": Hyprland las manda al
// escritorio especial "code" (hypr/hyprland.lua, regla "espacio-codigo").
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs

Singleton {
    id: root
    // [{ name, path, branch, changes, last }]
    property var list: []

    function refresh() { proc.running = true; }

    function claude(p) {
        Quickshell.execDetached(["kitty", "--class", "code-claude", "--directory", p.path,
                                 "--title", "claude · " + p.name, "claude"]);
    }
    function terminal(p) {
        Quickshell.execDetached(["kitty", "--class", "code-term", "--directory", p.path,
                                 "--title", ">_ " + p.name]);
    }
    function editor(p) {
        Quickshell.execDetached(["code", "--new-window", p.path]);
    }
    // mostrar / ocultar el espacio de código
    function toggleSpace() { Hyprland.dispatch('hl.dsp.workspace.toggle_special("code")'); }

    Process {
        id: proc
        command: ["bash", Quickshell.shellDir + "/scripts/projects.sh", Config.projectsDir]
        stdout: StdioCollector {
            onStreamFinished: {
                root.list = text.split("\n").filter(l => l.includes("\t")).map(l => {
                    const f = l.split("\t");
                    return { name: f[0], path: f[1], branch: f[2], changes: parseInt(f[3]) || 0, last: f[4] };
                });
            }
        }
    }
    Component.onCompleted: refresh()
}
