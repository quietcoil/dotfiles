// Projects — your projects (Config.projectsDir) and how to open them in the code workspace.
// Windows opened from here get the class "code-…": Hyprland sends them to the dev
// workspace, 5 (hypr/hyprland.lua, rule "dev-workspace").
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
    // Super+D: go to the dev workspace with the bar open; when already there, open / close it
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
