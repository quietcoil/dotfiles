// Extras — interruptores rápidos del centro de control:
//   caffeine:  la pantalla no se bloquea ni se apaga (inhibidor de inactividad de Wayland, en Bar.qml;
//              hypridle lo respeta). No se recuerda al reiniciar, a propósito.
//   night:     luz nocturna (hyprsunset, temperatura Config.nightTemp). Se recuerda al reiniciar.
//   game:      modo juego (Super+Shift+G): Hyprland sin animaciones, blur ni transparencias, avisos
//              silenciados (solo urgentes), sin espectro ni comprobar actualizaciones. Los valores de
//              Hyprland de antes se guardan en disco: si el shell se reinicia a mitad, sabe volver.
pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool caffeine: false
    property bool night: false
    property bool nightMissing: false        // hyprsunset no instalado

    function setNight(on) { night = on; nightFile.setText(on ? "1" : "0"); }

    // ── modo juego ──
    property bool game: false
    function setGame(on) {
        if (on === game) return;
        if (on) { game = true; gameOn.running = true; }
        else {
            game = false;
            const v = (gameFile.text() || "").trim().split(" ");       // "animaciones blur opacidad_activa opacidad_inactiva"
            const ok = v.length === 4;
            Quickshell.execDetached(["hyprctl", "eval", "hl.config({ animations = { enabled = " + (ok ? v[0] : "true") + " }, "
                + "decoration = { blur = { enabled = " + (ok ? v[1] : "true") + " }, active_opacity = " + (ok ? v[2] : "0.97")
                + ", inactive_opacity = " + (ok ? v[3] : "0.90") + " } })"]);
            gameFile.setText("");
        }
    }
    Process {
        id: gameOn
        command: ["sh", "-c",
            'g() { hyprctl getoption "$1" -j | jq -r "$2"; }; ' +
            'echo "$(g animations:enabled .bool) $(g decoration:blur:enabled .bool) $(g decoration:active_opacity .float) $(g decoration:inactive_opacity .float)"; ' +
            'hyprctl eval "hl.config({ animations = { enabled = false }, decoration = { blur = { enabled = false }, active_opacity = 1.0, inactive_opacity = 1.0 } })" >/dev/null']
        stdout: StdioCollector { onStreamFinished: gameFile.setText(text.trim()) }
    }
    FileView {
        id: gameFile
        path: Quickshell.statePath("game")
        printErrors: false
        onLoaded: root.game = gameFile.text().trim() !== ""     // seguía en modo juego al reiniciar el shell
    }

    Process {
        id: sunset
        running: root.night && !root.nightMissing
        command: ["hyprsunset", "-t", String(Config.nightTemp)]
        onExited: code => { if (code === 127) { root.nightMissing = true; root.night = false; } }
    }
    FileView {
        id: nightFile
        path: Quickshell.statePath("night")
        printErrors: false
        onLoaded: root.night = nightFile.text().trim() === "1"
    }
    Process {
        running: true
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => root.nightMissing = code !== 0
    }
}
