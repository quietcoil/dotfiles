// Projects — tus proyectos (Config.projectsDir) y cómo abrirlos en el espacio de código.
// Las ventanas que se abren desde aquí llevan la clase "code-…": Hyprland las manda al
// escritorio de desarrollo, el 5 (hypr/hyprland.lua, regla "escritorio-dev").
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
    // Super+D: ir al escritorio de desarrollo con la barra abierta; ya en él, abrirla / cerrarla
    function dev() {
        if (Hyprland.focusedWorkspace?.id === Config.codeWorkspace) Ui.code = !Ui.code;
        else { Hyprland.dispatch("hl.dsp.focus({ workspace = " + Config.codeWorkspace + " })"); Ui.code = true; }
    }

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
