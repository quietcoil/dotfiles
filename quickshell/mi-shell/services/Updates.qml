// Updates — pending package updates (checkupdates: repos, without touching the system database;
// paru -Qua: AUR). Checked at start and every 30 min. update() opens a terminal with paru -Syu
// (or yay, or pacman) and checks again when it closes.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var repo: []            // ["linux 6.1-1 -> 6.2-1", …]
    property var aur: []
    readonly property int count: repo.length + aur.length
    property bool checking: false
    property bool updating: false
    property date lastCheck

    function check() {
        if (checking || updating) return;
        checking = true;
        proc.running = true;
    }
    function update() {
        if (updating) return;
        updating = true;
        term.running = true;
    }

    Process {
        id: proc
        // "--AUR--" separates the two lists; checkupdates exits with 2 when there's nothing
        command: ["sh", "-c", "checkupdates 2>/dev/null; echo --AUR--; command -v paru >/dev/null && paru -Qua 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [r, a] = text.split("--AUR--");
                const lines = s => (s || "").split("\n").map(l => l.trim()).filter(l => l !== "" && !l.startsWith("::"));
                root.repo = lines(r);
                root.aur = lines(a);
                root.lastCheck = new Date();
            }
        }
        onExited: root.checking = false
    }
    Process {
        id: term
        command: ["kitty", "--class", "mi-shell-update", "--title", "UPDATE", "sh", "-c",
                  "if command -v paru >/dev/null; then paru -Syu; elif command -v yay >/dev/null; then yay -Syu; else sudo pacman -Syu; fi; " +
                  "echo; read -n1 -rsp 'Done · press any key to close'"]
        onExited: { root.updating = false; root.check(); }
    }
    Timer { interval: 30 * 60 * 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: if (!Extras.game) root.check() }   // not in game mode
}
