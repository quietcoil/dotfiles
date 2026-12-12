// Updates — paquetes por actualizar (checkupdates: repos, sin tocar la base de datos del sistema;
// paru -Qua: AUR). Se mira al arrancar y cada 30 min. update() abre una terminal con paru -Syu (o yay, o pacman)
// y vuelve a mirar al cerrarla.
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
        // separador "--AUR--" entre las dos listas; checkupdates sale con 2 si no hay nada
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
    Timer { interval: 30 * 60 * 1000; repeat: true; running: true; triggeredOnStart: true; onTriggered: if (!Extras.game) root.check() }   // en modo juego no
}
